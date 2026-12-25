#!/usr/bin/env bash
# One-command desktop setup for Arch: i3, polybar, rofi, picom, dunst.
#   ./install.sh         install packages, link configs, build the first theme
#   ./install.sh --dev   also run setup.sh (vim, node, go, zoxide, aliases)
# Safe to run again: existing files are moved to *.bak-<date> before linking.
set -euo pipefail

DOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"

bold() { printf '\033[1m%s\033[0m\n' "$*"; }
ok()   { printf '  \033[32m✓\033[0m %s\n' "$*"; }

command -v pacman >/dev/null || { echo "This installer is for Arch Linux (pacman not found)"; exit 1; }

PKGS=(
  i3-wm i3lock xss-lock            # window manager, lock screen, lock on sleep/idle
  polybar rofi picom dunst         # bar, launcher and menus, animations, notifications
  feh imagemagick                  # wallpaper, colour extraction
  playerctl                        # Spotify in the bar, media keys
  python                           # open-windows list in the bar
  maim xclip                       # screenshots to file and clipboard
  brightnessctl libnotify          # brightness keys, popups
  xorg-xprop xorg-xrandr xorg-setxkbmap xf86-input-libinput
  pavucontrol networkmanager
  polkit-gnome                     # password prompts, far lighter than the KDE agent
  ttf-nerd-fonts-symbols           # menu icons (2 MB); text uses your Iosevka Nerd Font
)

bold "Installing packages"
# -Syu: Arch only supports installing against a fresh package list, and a
# stale one is what makes mirrors return 404 for old package versions.
sudo pacman -Syu --needed "${PKGS[@]}"
ok "packages"
fc-list | grep -q "Iosevka Nerd Font" || echo "    note: Iosevka Nerd Font not found, text falls back to your default monospace font"

link() {  # link <source in repo> <target>
  local src="$DOT/$1" dst="$2"
  mkdir -p "$(dirname "$dst")"
  if [[ -L "$dst" ]]; then
    rm "$dst"
  elif [[ -e "$dst" ]]; then
    mv "$dst" "$dst.bak-$STAMP"
    echo "    moved old $dst to $dst.bak-$STAMP"
  fi
  ln -s "$src" "$dst"
}

bold "Linking configs"
link i3/config         "$HOME/.config/i3/config"
link i3/scripts        "$HOME/.config/i3/scripts"
link wallpapers        "$HOME/.config/i3/wallpapers"
link polybar           "$HOME/.config/polybar"
link rofi              "$HOME/.config/rofi"
link picom             "$HOME/.config/picom"
link dunst             "$HOME/.config/dunst"
link kitty/kitty.conf  "$HOME/.config/kitty/kitty.conf"
link polybar/fonts     "$HOME/.local/share/fonts/bar"
fc-cache "$HOME/.local/share/fonts"
ok "configs linked into ~/.config"

bold "Touchpad tap-to-click"
sudo install -Dm644 "$DOT/x11/30-touchpad.conf" /etc/X11/xorg.conf.d/30-touchpad.conf
ok "/etc/X11/xorg.conf.d/30-touchpad.conf"

bold "Building the first colour theme"
state="$HOME/.cache/theme/wallpaper"
mkdir -p "${state%/*}"
wall="$(cat "$state" 2>/dev/null || true)"
if [[ ! -f "$wall" ]]; then
  wall="$(find -L "$HOME/.config/i3/wallpapers" -maxdepth 1 -type f -iregex '.*\.\(jpe?g\|png\|webp\)' | sort | head -1)"
fi
echo "$wall" >"$state"
"$HOME/.config/i3/scripts/theme" "$wall" --no-reload
ok "theme from ${wall##*/}"

if [[ "${1:-}" == "--dev" ]]; then
  bold "Dev tools"
  "$DOT/setup.sh"
fi

bold "Done"
cat <<EOF
  Log out, pick "i3" in the session menu on the login screen, and log in.
  Alt + /  shows every keybinding.
  Run  $DOT/verify.sh  to check the setup.
EOF
