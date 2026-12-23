#!/bin/sh
# Pick an entry from the clipboard history and copy it again.
entry=$(cliphist list | rofi -dmenu -p Clipboard -display-columns 2) || exit 0
[ -n "$entry" ] && printf '%s' "$entry" | cliphist decode | wl-copy
