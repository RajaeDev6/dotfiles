#!/usr/bin/env bash
# Checks the automatic items in CHECKLIST.md. Exit code is the number of failures.
DOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
C="$HOME/.config"
T="$HOME/.cache/theme"
pass=0 fail=0 skip=0

if [[ -t 1 ]]; then G=$'\033[32m' R=$'\033[31m' D=$'\033[2m' B=$'\033[1m' N=$'\033[0m'; else G= R= D= B= N=; fi
check() {  # check <id> <description> <command...>
  local id=$1 desc=$2; shift 2
  local out
  if out=$("$@" 2>&1); then
    printf '  %s✓%s %-4s %s\n' "$G" "$N" "$id" "$desc"; pass=$((pass + 1))
  else
    printf '  %s✗%s %-4s %s\n' "$R" "$N" "$id" "$desc"; fail=$((fail + 1))
    [[ -n "$out" ]] && printf '         %s%s%s\n' "$D" "$(head -3 <<<"$out" | tr '\n' ' ')" "$N"
  fi
}
skipped() { printf '  %s-  %-4s %s (%s)%s\n' "$D" "$1" "$2" "$3" "$N"; skip=$((skip + 1)); }
section() { printf '\n%s%s%s\n' "$B" "$1" "$N"; }

in_i3=0
[[ -n "${DISPLAY:-}" ]] && pgrep -x i3 >/dev/null && i3-msg -t get_version >/dev/null 2>&1 && in_i3=1

pkgs=$(sed -n '/^PKGS=(/,/^)/p' "$DOT/install.sh" | sed 's/#.*//' | tr -s ' ()' '\n' | grep -v '^PKGS=\?$' | grep .)
link_ok() { [[ "$(readlink -f "$1")" == "$(readlink -f "$DOT/$2")" ]] || { echo "$1 is not linked to $DOT/$2"; return 1; }; }
grep_q() { grep -Eq "$@" || { echo "missing: $1"; return 1; }; }

section "Install"
check P1 "packages installed" pacman -T $pkgs
check P2 "Iosevka and icon fonts available" bash -c 'fc-list | grep -q "Iosevka Nerd Font" && fc-list | grep -q "Symbols Nerd Font"'
check P3 "i3 session on the login screen" test -f /usr/share/xsessions/i3.desktop
check P4 "polkit agent present" bash -c 'test -x /usr/lib/polkit-kde-authentication-agent-1 || test -x /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1'
check P5 "configs linked into ~/.config" bash -c "$(declare -f link_ok); DOT='$DOT'
  link_ok $C/i3/config i3/config && link_ok $C/i3/scripts i3/scripts && link_ok $C/i3/wallpapers wallpapers &&
  link_ok $C/polybar polybar && link_ok $C/rofi rofi && link_ok $C/picom picom &&
  link_ok $C/dunst dunst && link_ok $C/kitty/kitty.conf kitty/kitty.conf"
check P6 "tap-to-click config installed" test -f /etc/X11/xorg.conf.d/30-touchpad.conf

section "Fixed from the old dotfiles"
check F1 "no forest launcher, pywal or --experimental-backends" bash -c \
  "! grep -rnE 'polybar/forest|wal -[iR]|\.cache/wal|experimental-backends' --exclude='*.bak' '$DOT'/{i3,polybar,picom,rofi,dunst}"
check F2 "setup.sh quote and sudo clone fixed" bash -c "! grep -nE \"set -o vi\\\"|sudo (git clone|mkdir -p ~)\" '$DOT/setup.sh'"
check F3 "kitty font is installed" bash -c "f=\$(sed -nE 's/^font_family +family=\"([^\"]+)\".*/\\1/p' '$DOT/kitty/kitty.conf'); [ -n \"\$f\" ] && fc-list | grep -q \"\$f\""
check F4 "scripts executable and valid" bash -c "for f in '$DOT'/i3/scripts/* '$DOT'/rofi/scripts/* '$DOT'/polybar/scripts/* '$DOT'/polybar/launch.sh '$DOT'/install.sh; do
  [ -x \"\$f\" ] || { echo \"not executable: \$f\"; exit 1; }; if head -1 \"\$f\" | grep -q python; then python3 -c \"import ast,sys; ast.parse(open(sys.argv[1]).read())\" \"\$f\"; else bash -n \"\$f\"; fi || exit 1; done"

section "i3"
check I1 "config validates (i3 -C)" bash -c "command -v i3 >/dev/null || { echo 'i3 not installed'; exit 1; }; out=\$(i3 -C -c '$DOT/i3/config' 2>&1); ! grep -qiE 'error|warn' <<<\"\$out\" || { echo \"\$out\"; exit 1; }"
check I2 "Alt is main key, Super is extra" bash -c "grep -qx 'set \$mod Mod1' '$DOT/i3/config' && grep -qx 'set \$sup Mod4' '$DOT/i3/config'"
if (( in_i3 )); then
  check I3 "Caps Lock is Escape (live)" bash -c 'setxkbmap -query | grep -q caps:escape'
else
  check I3 "Caps Lock is Escape (config)" grep -q 'setxkbmap -option caps:escape' "$DOT/i3/config"
fi
check I4 "gaps set" bash -c "grep -qx 'gaps inner 8' '$DOT/i3/config' && grep -qx 'gaps top 42' '$DOT/i3/config'"
check I5 "border colours from theme" bash -c "grep -q 'include ~/.cache/theme/i3-colors.conf' '$DOT/i3/config' && grep -q '^client.focused ' '$T/i3-colors.conf'"
check I6 "volume, mic, brightness, media, Print keys bound" bash -c "for k in XF86AudioRaiseVolume XF86AudioLowerVolume XF86AudioMute XF86AudioMicMute \
  XF86MonBrightnessUp XF86MonBrightnessDown XF86AudioPlay XF86AudioNext XF86AudioPrev 'Print' 'Shift+Print' 'Ctrl+Print'; do
  grep -qF \"bindsym \$k \" '$DOT/i3/config' || { echo \"unbound: \$k\"; exit 1; }; done"

section "Theme from wallpaper"
check T1 "theme files exist" bash -c "for f in colors.sh polybar.ini rofi.rasi dunstrc kitty.conf i3-colors.conf lock.png; do
  [ -s '$T'/\$f ] || { echo \"missing: $T/\$f\"; exit 1; }; done"
check T2 "colours are valid hex" bash -c "[ -s '$T/colors.sh' ] || { echo 'no colors.sh yet'; exit 1; }; grep -vE '^wallpaper=' '$T/colors.sh' | grep -vqE '^[a-z0-9]+=#[0-9A-Fa-f]{6}\$' && { grep -vE '^wallpaper=|=#[0-9A-Fa-f]{6}\$' '$T/colors.sh'; exit 1; } || true"
check T3 "Super+C next wallpaper, Super+Shift+C picker" bash -c "grep -q '^bindsym \$sup+c exec .*wallpaper next' '$DOT/i3/config' && grep -q '^bindsym \$sup+Shift+c exec .*/wallpapers' '$DOT/i3/config'"

section "Launcher"
check R1 "rofi theme parses" bash -c "rofi -config '$DOT/rofi/config.rasi' -dump-theme >/dev/null"
check R2 "Alt+D launcher, Alt+Tab switcher" bash -c "grep -q '^bindsym \$mod+d exec.*rofi -show drun' '$DOT/i3/config' && grep -q '^bindsym \$mod+Tab exec.*rofi -show window' '$DOT/i3/config'"

section "Bar"
check B1 "custom config, under 200 lines" bash -c "[ \$(wc -l < '$DOT/polybar/config.ini') -lt 200 ] && [ ! -e '$DOT/polybar/modules.ini' ]"
check B2 "all modules present" bash -c "for m in workspaces windows date spotify volume network battery keys power; do
  grep -q \"^\\[module/\$m\\]\" '$DOT/polybar/config.ini' || { echo \"missing module: \$m\"; exit 1; }; done"
check B3 "Spotify follows events" grep -q -- '--follow' "$DOT/polybar/scripts/spotify"
check B7 "window list follows i3 events" grep -q -- "subscribe" "$DOT/polybar/scripts/windows"

section "Menus"
check M1 "power menu options and confirmation" bash -c "f='$DOT/rofi/scripts/powermenu'; for w in Lock Sleep 'Log out' Restart 'Power off'; do grep -q \"\$w\" \"\$f\" || { echo \"missing: \$w\"; exit 1; }; done
  [ \$(grep -c 'confirm \"' \"\$f\") -ge 3 ]"
check M2 "cheatsheet lists 40+ bindings" bash -c "n=\$(grep -c '^## ' '$DOT/i3/config'); [ \$n -ge 40 ] || { echo \"only \$n described bindings\"; exit 1; }"
check M3 "Alt+/ and bar icon open the cheatsheet" bash -c "grep -q '^bindsym \$mod+slash exec.*/keys' '$DOT/i3/config' && grep -q 'click-left = .*scripts/keys' '$DOT/polybar/config.ini'"

section "Session services"
if (( in_i3 )); then
  check S1 "picom running" pgrep -x picom
  check S2 "polybar running" pgrep -x polybar
  check S3 "dunst running" pgrep -x dunst
  check S4 "xss-lock running" pgrep -x xss-lock
  check L1 "i3 + polybar + picom + dunst under 150 MB" bash -c "kb=\$(ps -C i3,polybar,picom,dunst -o rss= | awk '{s+=\$1} END{print s+0}'); echo \"\$((kb/1024)) MB\"; [ \$kb -lt 153600 ]"
else
  for s in "S1 picom running" "S2 polybar running" "S3 dunst running" "S4 xss-lock running" "L1 memory use"; do
    skipped "${s%% *}" "${s#* }" "run inside i3"
  done
fi

printf '\n%s%d passed%s, %s%d failed%s, %d skipped. Manual items are in CHECKLIST.md\n' \
  "$G" "$pass" "$N" "$( ((fail)) && echo "$R")" "$fail" "$N" "$skip"
exit "$fail"
