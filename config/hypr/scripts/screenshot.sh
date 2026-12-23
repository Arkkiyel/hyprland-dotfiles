#!/usr/bin/env bash
# Take a screenshot.
#
#   screenshot.sh area     select an area on the frozen screen
#   screenshot.sh screen   capture the whole screen
#   screenshot.sh window   capture the active window
#
# Images are saved in ~/Pictures/Screenshots and copied to the clipboard.
# Click the notification to edit the image.

folder="${SCREENSHOT_DIR:-$HOME/Pictures/Screenshots}"

# Print an unused file name for a new screenshot.
new_file() {
    mkdir -p "$folder"
    local base number=1 file
    base="$folder/Screenshot_$(date +%Y%m%d_%H%M%S)"
    file="$base.png"
    while [ -e "$file" ]; do
        file="${base}_$number.png"
        number=$((number + 1))
    done
    echo "$file"
}

copy_image() { wl-copy --type image/png <"$1"; }

copy_and_notify() {
    copy_image "$1"
    local action
    action=$(timeout 120 notify-send -a Screenshot -i "$1" -A default=Edit \
        "Screenshot saved" "$(basename "$1") - click to edit")
    [ "$action" = default ] && exec spectacle --edit-existing "$1"
}

# crop SOURCE TARGET X Y WIDTH HEIGHT
crop() {
    python3 -I - "$@" <<'PYTHON'
import sys
from PIL import Image

source, target = sys.argv[1:3]
x, y, width, height = map(int, sys.argv[3:])
image = Image.open(source).convert("RGB")
box = (x, y, min(image.width, x + width), min(image.height, y + height))
image.crop(box).save(target, compress_level=3)
PYTHON
}

# Freeze the screen and open the area picker (quickshell/screenshot.qml).
select_area() {
    if [ -z "$SCREENSHOT_DIR" ] && pgrep -u "$UID" -f 'qs .*quickshell/screenshot.qml' >/dev/null; then
        exit 0 # already open
    fi

    local monitor name frozen="$XDG_RUNTIME_DIR/screenshot-$$.ppm"
    monitor=$(hyprctl monitors -j | jq -c '.[] | select(.focused)')
    name=$(jq -r .name <<<"$monitor")
    grim -t ppm -o "$name" "$frozen" || exit 1

    # Visible windows, topmost first, relative to the monitor
    SCREENSHOT_WINDOWS=$(hyprctl clients -j | jq -c --argjson monitor "$monitor" '
        [.[] | select(.mapped and (.hidden | not) and .workspace.id == $monitor.activeWorkspace.id)]
        | sort_by([(.floating | not), .focusHistoryID])
        | map({x: (.at[0] - $monitor.x), y: (.at[1] - $monitor.y), w: .size[0], h: .size[1]})')
    SCREENSHOT_IMAGE=$frozen
    SCREENSHOT_MONITOR=$name
    SCREENSHOT_SCRIPT=$(realpath "$0")
    export SCREENSHOT_WINDOWS SCREENSHOT_IMAGE SCREENSHOT_MONITOR SCREENSHOT_SCRIPT
    exec qs -n -p "$HOME/.config/hypr/quickshell/screenshot.qml"
}

# Called by the area picker: finish ACTION IMAGE X Y WIDTH HEIGHT
finish() {
    local action=$1 frozen=$2 result
    if [ "$action" = copy ]; then
        result="$frozen.crop.png"
    else
        result=$(new_file)
    fi
    crop "$frozen" "$result" "${@:3:4}" || exit 1
    rm -f "$frozen"

    case "$action" in
        copy)
            copy_image "$result"
            rm -f "$result"
            notify-send -a Screenshot "Copied to clipboard"
            ;;
        edit)
            copy_image "$result"
            exec spectacle --edit-existing "$result"
            ;;
        *) copy_and_notify "$result" ;;
    esac
}

capture_window() {
    local geometry file
    geometry=$(hyprctl activewindow -j | jq -r 'select(.at) | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"')
    file=$(new_file)
    grim ${geometry:+-g "$geometry"} "$file" && copy_and_notify "$file"
}

capture_screen() {
    local file
    file=$(new_file)
    grim "$file" && copy_and_notify "$file"
}

case "$1" in
    area) select_area ;;
    window) capture_window ;;
    finish) finish "${@:2}" ;;
    *) capture_screen ;;
esac
