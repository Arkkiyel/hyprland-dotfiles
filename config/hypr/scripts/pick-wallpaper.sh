#!/usr/bin/env bash
# Pick a wallpaper from ~/Pictures/Wallpapers with image previews.
folder="$HOME/Pictures/Wallpapers"
mkdir -p "$folder"

layout='
    window { width: 900px; }
    entry { placeholder: "search..."; }
    listview { columns: 3; lines: 2; spacing: 12px; fixed-columns: true; }
    element { orientation: vertical; padding: 12px; spacing: 8px; }
    element-icon { size: 220px; horizontal-align: 0.5; }
    element-text { horizontal-align: 0.5; }'

list_images() {
    find "$folder" -maxdepth 1 -type f \
        \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) -printf '%f\n' | sort
}

choice=$(
    list_images |
        while IFS= read -r name; do printf '%s\0icon\x1f%s\n' "$name" "$folder/$name"; done |
        rofi -dmenu -i -show-icons -p Wallpaper -theme-str "$layout"
) || exit 0

[ -n "$choice" ] && exec "$HOME/.config/hypr/scripts/wallpaper.sh" --adjust "$folder/$choice"
