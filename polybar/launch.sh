#!/usr/bin/env bash
# Starts one bar per connected monitor.
polybar-msg cmd quit >/dev/null 2>&1 || killall -q polybar
while pgrep -u "$UID" -x polybar >/dev/null; do sleep 0.1; done
if command -v xrandr >/dev/null; then
  for m in $(xrandr --query | awk '/ connected/{print $1}'); do
    MONITOR=$m polybar -q main -c "$HOME/.config/polybar/config.ini" &
  done
else
  polybar -q main -c "$HOME/.config/polybar/config.ini" &
fi
disown -a
