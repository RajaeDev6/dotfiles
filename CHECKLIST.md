# i3 desktop checklist

Run `./verify.sh` to check every **auto** item. Items that need eyes or hands
are marked **manual**. Run it again from inside the i3 session to also check
the running services. IDs match the output of `verify.sh`.

## Install
- [ ] **P1** auto: every package in `install.sh` is installed
- [ ] **P2** auto: Iosevka Nerd Font (text) and Symbols Nerd Font (icons) are available
- [ ] **P3** auto: i3 shows up as a session on the login screen (`/usr/share/xsessions/i3.desktop`)
- [ ] **P4** auto: a polkit agent exists (KDE's or polkit-gnome)
- [ ] **P5** auto: configs in `~/.config` are symlinks into this repo
- [ ] **P6** auto: tap-to-click config installed in `/etc/X11/xorg.conf.d`

## Fixed from the old dotfiles
- [ ] **F1** auto: no leftover references to the missing forest launcher, pywal or `--experimental-backends`
- [ ] **F2** auto: `setup.sh` no longer writes a stray quote or clones with sudo
- [ ] **F3** auto: kitty uses a font that is actually installed
- [ ] **F4** auto: all scripts are executable and pass `bash -n`

## i3
- [ ] **I1** auto: `i3 -C` validates the config with no errors
- [ ] **I2** auto: Alt is the main modifier, Super is the extra one
- [ ] **I3** auto: Caps Lock is mapped to Escape (config line; live check inside i3)
- [ ] **I4** auto: gaps are set (inner 8, top 42 for the floating bar)
- [ ] **I5** auto: focused-window border colour comes from the generated theme
- [ ] **I6** auto: volume, mic, brightness, media and Print keys are all bound
- [ ] **I7** manual: windows open with an animation and keep 8px gaps around them

## Theme from wallpaper
- [ ] **T1** auto: the theme files exist (colours, polybar, rofi, dunst, kitty, i3, lock image)
- [ ] **T2** auto: every colour in `colors.sh` is a valid hex value
- [ ] **T3** auto: Super+C is bound to `wallpaper next`, Super+Shift+C to the picker
- [ ] **T4** manual: Super+C fades to the next wallpaper and the bar, borders, rofi and kitty change colour

## Launcher (rofi)
- [ ] **R1** auto: the rofi theme parses
- [ ] **R2** auto: Alt+D opens the launcher, Alt+Tab the window switcher
- [ ] **R3** manual: the launcher pops up in the centre with icons and a scale-in animation

## Bar (polybar)
- [ ] **B1** auto: the config is custom (under 200 lines, no copied module packs)
- [ ] **B2** auto: modules present: workspaces, open windows, clock, Spotify, volume, Wi-Fi, battery, keys, power
- [ ] **B3** auto: the Spotify script follows playerctl events rather than polling
- [ ] **B4** manual: the bar floats at the top with rounded corners
- [ ] **B5** manual: the Spotify title shows while music plays, clicks control playback, it hides when Spotify closes
- [ ] **B6** manual: clicking the clock shows a calendar, clicking Wi-Fi shows networks, right-click volume opens the mixer
- [ ] **B7** auto: the open-windows list follows i3 events rather than polling; manual: clicking an app focuses it

## Menus
- [ ] **M1** auto: the power menu offers Lock, Sleep, Log out, Restart, Power off, with confirmation on the last three
- [ ] **M2** auto: the keybinding cheatsheet lists 40+ bindings from the i3 config
- [ ] **M3** auto: Alt+/ and the keyboard icon in the bar both open the cheatsheet
- [ ] **M4** manual: the power button in the bar opens the menu under it, and Lock, Sleep and Power off work

## Session services (checked only inside i3)
- [ ] **S1** auto: picom is running
- [ ] **S2** auto: polybar is running
- [ ] **S3** auto: dunst (notifications) is running
- [ ] **S4** auto: xss-lock is running (locks before sleep)
- [ ] **S5** manual: volume and brightness keys show a progress popup at the top right
- [ ] **S6** manual: Print saves to `~/Pictures/Screenshots` and copies to the clipboard

## Lightweight
- [ ] **L1** auto (inside i3): i3 + polybar + picom + dunst use under 150 MB of memory together
