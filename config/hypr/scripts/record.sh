#!/usr/bin/env bash
# Record the screen.
#
#   record.sh area     select an area first
#   record.sh screen   record the whole screen
#
# Running it again in either mode stops and saves the recording.

if pidof gpu-screen-recorder >/dev/null; then
    exec caelestia record
fi

theme_color() {
    sed -n "s/^ *$1 = \"\([0-9a-fA-F]*\)\".*/\1/p" \
        "${XDG_STATE_HOME:-$HOME/.local/state}/theme-colors/hyprland.lua" 2>/dev/null
}

if [ "$1" = area ]; then
    pidof slurp >/dev/null && exit 0 # already selecting
    border=$(theme_color primary)
    fill=$(theme_color primaryContainer)
    area=$(slurp -d -w 3 -b 00000066 -c "${border:-cf4f82}ff" -s "${fill:-ffc2d8}22" -f '%wx%h+%x+%y') || exit 0
    sleep 0.2 # wait for the selection frame to disappear
    exec caelestia record -s -r "$area"
fi
exec caelestia record -s
