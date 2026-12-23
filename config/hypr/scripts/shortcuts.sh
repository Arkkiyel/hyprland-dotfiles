#!/bin/sh
# Toggle the list of keyboard shortcuts (Super+F1).
widget="$HOME/.config/hypr/quickshell/shortcuts.qml"
qs kill -p "$widget" >/dev/null 2>&1 || exec qs -p "$widget"
