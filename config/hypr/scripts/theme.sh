#!/bin/sh
# Switch between the fixed pink palette and colors taken from the wallpaper.
#
#   theme.sh             toggle
#   theme.sh pink        always use caelestia/pink.json
#   theme.sh wallpaper   follow the wallpaper

state="${XDG_STATE_HOME:-$HOME/.local/state}"
mode_file="$state/theme-colors/mode"

mode=$1
if [ -z "$mode" ]; then
    if [ "$(cat "$mode_file" 2>/dev/null)" = pink ]; then mode=wallpaper; else mode=pink; fi
fi

case "$mode" in
    pink) label="Soft pink" ;;
    wallpaper) label="Follow wallpaper" ;;
    *)
        echo "Usage: ${0##*/} [pink|wallpaper]" >&2
        exit 1
        ;;
esac

mkdir -p "${mode_file%/*}"
echo "$mode" >"$mode_file"

# Setting the wallpaper again makes Caelestia regenerate all colors.
grep -q '"name": *"dynamic"' "$state/caelestia/scheme.json" || caelestia scheme set -n dynamic
caelestia wallpaper -f "$(cat "$state/caelestia/wallpaper/path.txt")" && notify-send "Theme" "$label"
