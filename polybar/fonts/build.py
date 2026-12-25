#!/usr/bin/env python3
"""Builds the bar's fonts. Only needed when a glyph changes:

    pip install fonttools brotli
    python build.py <nunito-sans variable font>

Bar Icons holds Phosphor icons (MIT) plus shapes polybar cannot draw itself:
pill ends, numbered discs and progress rings. Every glyph fills a square em
with no descent, so polybar centres it on the bar at any size.
"""
import json
import math
import sys
from pathlib import Path

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.areaPen import AreaPen
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.recordingPen import RecordingPen
from fontTools.pens.reverseContourPen import ReverseContourPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.svgLib.path import parse_path
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

HERE = Path(__file__).parent
EM = 1000
MID = EM / 2
STEPS = 10
ICONS = json.loads((HERE / "phosphor.json").read_text())

glyphs, widths, cmap = {}, {}, {}


def add(name, code, draw, width=EM):
    pen = TTGlyphPen(None)
    draw(pen)
    glyphs[name], widths[name], cmap[code] = pen.glyph(), width, name


def polygon(pen, points):
    pen.moveTo(points[0])
    for p in points[1:]:
        pen.lineTo(p)
    pen.closePath()


def arc(cx, cy, r, start, end):
    """Points along a circle, in clockwise degrees from twelve o'clock."""
    n = max(2, int(abs(end - start) / 3))
    angles = (math.radians(start + (end - start) * i / n) for i in range(n + 1))
    return [(cx + r * math.sin(a), cy + r * math.cos(a)) for a in angles]


def icon(path, size):
    k = size / 256
    pad = (EM - size) / 2

    def draw(pen):
        quad = Cu2QuPen(pen, 1)
        parse_path(path, TransformPen(quad, (k, 0, 0, -k, pad, EM - pad)))
    return draw


def cut_out(pen, draw):
    """Draws every contour anticlockwise so it punches through a disc."""
    record = RecordingPen()
    draw(record)
    contour = RecordingPen()
    for step in record.value:
        contour.value.append(step)
        if step[0] == "closePath":
            area = AreaPen()
            contour.replay(area)
            contour.replay(pen if area.value > 0 else ReverseContourPen(pen))
            contour = RecordingPen()


# Pill ends reach slightly past their advance so no seam shows at the join.
OVERLAP = 25
# Slightly taller than the em, so rounding never leaves them short of the bar.
CAP = MID + 20


def cap_left(pen):
    polygon(pen, arc(MID, MID, CAP, 180, 360) + [(MID + OVERLAP, MID + CAP), (MID + OVERLAP, MID - CAP)])


def cap_right(pen):
    polygon(pen, arc(0, MID, CAP, 0, 180) + [(-OVERLAP, MID - CAP), (-OVERLAP, MID + CAP)])


def ring(fraction, outer=490, stroke=90):
    inner, middle, half = outer - stroke, outer - stroke / 2, stroke / 2

    def draw(pen):
        if fraction >= 1:
            polygon(pen, arc(MID, MID, outer, 0, 357))
            polygon(pen, arc(MID, MID, inner, 357, 0))
        elif fraction > 0:
            end = 360 * fraction
            a = math.radians(end)
            tip = (MID + middle * math.sin(a), MID + middle * math.cos(a))
            polygon(pen, arc(MID, MID, outer, 0, end)
                    + arc(*tip, half, end + 90, end + 180)[1:]
                    + arc(*tip, half, end + 180, end + 270)[1:]
                    + arc(MID, MID, inner, end, 0)[1:]
                    + arc(MID, MID + middle, half, 180, 360)[1:])
    return draw


def gauge(fraction, name):
    """A ring on a hairline track with an icon in the middle, as one glyph."""
    def draw(pen):
        ring(1, outer=462, stroke=34)(pen)
        ring(fraction)(pen)
        icon(ICONS[name], 560)(pen)
    return draw


def main(source):
    build_text(source)
    bold = TTFont(HERE / "NunitoSans-Bold.ttf")
    digits, names = bold.getGlyphSet(), bold.getBestCmap()

    def disc(number):
        def draw(pen):
            polygon(pen, arc(MID, MID, MID, 0, 357))
            text = str(number)
            k = 0.62 if len(text) == 1 else 0.52
            advance = sum(digits[names[ord(c)]].width for c in text) * k
            x, y = MID - advance / 2, MID - 705 * k / 2
            for c in text:
                g = digits[names[ord(c)]]
                g.draw(TransformPen(ReverseContourPen(pen), (k, 0, 0, k, x, y)))
                x += g.width * k
        return draw

    def power(pen):
        polygon(pen, arc(MID, MID, CAP, 0, 357))
        cut_out(pen, icon(ICONS["power"], 540))

    add(".notdef", 0xFFFF, lambda pen: None)
    add("space", 0x20, lambda pen: None, 250)
    add("cap_left", 0xE000, cap_left, 500)
    add("cap_right", 0xE001, cap_right, 500)
    add("power_disc", 0xE002, power)
    for n in range(1, 11):
        add(f"disc_{n}", 0xE010 + n, disc(n))
    for base, name in ((0xE020, "speaker"), (0xE030, "battery"), (0xE040, "bolt")):
        for n in range(STEPS + 1):
            add(f"{name}_{n}", base + n, gauge(n / STEPS, f"mini_{name}"))
    add("speaker_muted", 0xE050, gauge(0, "mini_muted"))
    for i, (name, path) in enumerate(ICONS.items()):
        if name.startswith("mini_"):
            continue
        # Weaker signal keeps the missing arcs as hairlines.
        if name in ("wifi_0", "wifi_1", "wifi_2"):
            path += " " + ICONS["wifi_track"]
        add(name, 0xE100 + i, icon(path, EM))
    cmap.pop(0xFFFF)

    fb = FontBuilder(EM, isTTF=True)
    fb.setupGlyphOrder(list(glyphs))
    fb.setupCharacterMap(cmap)
    fb.setupGlyf(glyphs)
    table = fb.font["glyf"]
    fb.setupHorizontalMetrics(
        {n: (w, getattr(table[n], "xMin", 0)) for n, w in widths.items()})
    fb.setupHorizontalHeader(ascent=EM, descent=0)
    fb.setupNameTable({"familyName": "Bar Icons", "styleName": "Regular"})
    fb.setupOS2(sTypoAscender=EM, sTypoDescender=0, usWinAscent=EM, usWinDescent=0)
    fb.setupPost()
    fb.save(HERE / "BarIcons.ttf")
    for code, name in sorted(cmap.items()):
        print(f"U+{code:04X}  {name}")


def build_text(source):
    for style, weight in (("SemiBold", 600), ("Bold", 700)):
        font = instantiateVariableFont(TTFont(source), {"wght": weight})
        font.flavor = None
        for r in list(font["name"].names):
            if r.nameID in (1, 2, 3, 4, 6, 16, 17, 21, 22, 25):
                font["name"].removeNames(nameID=r.nameID)
        for i, value in {1: "Nunito Sans", 2: style, 3: f"NunitoSans-{style}",
                         4: f"Nunito Sans {style}", 6: f"NunitoSans-{style}"}.items():
            font["name"].setName(value, i, 3, 1, 0x409)
        font["OS/2"].usWeightClass = weight
        font.save(HERE / f"NunitoSans-{style}.ttf")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
