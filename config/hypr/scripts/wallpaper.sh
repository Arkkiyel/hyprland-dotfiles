#!/usr/bin/env bash
# Set the wallpaper.
#
#   wallpaper.sh IMAGE                  use the image, cropped around its center
#   wallpaper.sh IMAGE X Y WIDTH HEIGHT use part of the image (fractions from 0 to 1)
#   wallpaper.sh --adjust [IMAGE]       choose the visible part in a window

state="${XDG_STATE_HOME:-$HOME/.local/state}"
folder="$state/wallpaper-position"
mkdir -p "$folder"

fail() {
    notify-send "Wallpaper" "$1"
    echo "$1" >&2
    exit 1
}

if [ "$1" = --adjust ]; then
    image=${2:-$(cat "$folder/original" 2>/dev/null || cat "$state/caelestia/wallpaper/path.txt" 2>/dev/null)}
    [ -f "$image" ] || fail "Image not found"
    WALLPAPER_IMAGE=$(realpath "$image") exec qs -n -p "$HOME/.config/hypr/quickshell/wallpaper-position.qml"
fi

[ -f "$1" ] || fail "Image not found"
image=$(realpath "$1")

if [ $# -eq 5 ]; then
    cropped="$folder/crop-$(date +%s%N).png"
    filter="crop=iw*$4:ih*$5:iw*$2:ih*$3,scale=1920:1080:flags=lanczos,setsar=1"
    if ! ffmpeg -v error -y -i "$image" -vf "$filter" -frames:v 1 -update 1 "$cropped"; then
        rm -f "$cropped"
        fail "Could not apply the image"
    fi
    caelestia wallpaper -f "$cropped" || exit 1
    find "$folder" -maxdepth 1 -name 'crop-*.png' ! -path "$cropped" -delete
else
    caelestia wallpaper -f "$image" || exit 1
fi

printf '%s' "$image" >"$folder/original"
