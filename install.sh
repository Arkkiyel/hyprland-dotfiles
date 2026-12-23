#!/usr/bin/env bash
# Copy the configuration to your home folder.
#
#   ./install.sh             install; files that would change are backed up first
#   ./install.sh --dry-run   only list what would change
#
# Nothing outside your home folder is touched and no packages are installed.
set -euo pipefail

repo=$(cd "$(dirname "$0")" && pwd)
backup="$HOME/.hyprland-dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
dry_run=false

case "${1:-}" in
    "") ;;
    --dry-run) dry_run=true ;;
    *)
        echo "Usage: ${0##*/} [--dry-run]" >&2
        exit 1
        ;;
esac

required=(
    brightnessctl busctl caelestia cliphist fastfetch ffmpeg fish gpu-screen-recorder grim hyprctl
    hyprlock jq konsole nm-applet notify-send playerctl python3 qs rofi slurp spectacle wl-copy wpctl
)
missing=()
for name in "${required[@]}"; do
    command -v "$name" >/dev/null || missing+=("$name")
done
if [ ${#missing[@]} -gt 0 ]; then
    echo "Missing commands (see the README): ${missing[*]}"
fi

# Print a file; desktop entries need the real home folder instead of @HOME@.
render() {
    if [[ $1 == *.desktop ]]; then sed "s|@HOME@|$HOME|g" "$1"; else cat "$1"; fi
}

install_file() {
    local source=$1 target=$2 relative=${2#"$HOME"/} action=create
    if [ -e "$target" ]; then
        render "$source" | cmp -s - "$target" && return
        action=update
    fi
    echo "$action  ~/$relative"
    if $dry_run; then return; fi

    if [ "$action" = update ]; then
        mkdir -p "$(dirname "$backup/$relative")"
        cp -p "$target" "$backup/$relative"
    fi
    mkdir -p "$(dirname "$target")"
    render "$source" >"$target"
    if [ -x "$source" ]; then chmod +x "$target"; fi
}

# install_tree FOLDER DESTINATION
install_tree() {
    local file
    while IFS= read -r -d '' file; do
        install_file "$repo/$1/$file" "$2/$file"
    done < <(find "$repo/$1" -name __pycache__ -prune -o -type f -printf '%P\0' | sort -z)
}

install_tree config "$HOME/.config"
install_tree local "$HOME/.local"

if $dry_run; then
    echo "Dry run, nothing was changed."
    exit 0
fi
if [ -d "$backup" ]; then echo "Previous files: ~/${backup#"$HOME"/}"; fi
echo "Done. Log out and choose Hyprland on the login screen."
