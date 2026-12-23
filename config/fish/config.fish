if test -f /usr/share/cachyos-fish-config/cachyos-config.fish
    source /usr/share/cachyos-fish-config/cachyos-config.fish
end

# Terminal greeting: system information next to ASCII art that fits the window.
# Choose the artwork with the `ascii` command.
function fish_greeting
    set -l folder ~/.config/fastfetch

    # The distribution logo, or no artwork yet
    if test -f $folder/use-default; or not test -f $folder/ascii.txt
        fastfetch -c none
        return
    end

    sleep 0.25 # wait for Hyprland to settle the window size
    set -l size (stty size 2>/dev/null | string split ' ')
    set -l rows 40
    set -l columns 100
    if test (count $size) -eq 2
        set rows $size[1]
        set columns $size[2]
    end

    if test $rows -lt 32
        fastfetch --logo none # too short for artwork
        return
    end

    set -l config $folder/config.jsonc
    if test $rows -ge 44 -a $columns -ge 120; and test -f $folder/ascii-large.txt
        set config $folder/large.jsonc
    end

    # Cut long lines at the edge instead of wrapping them through the artwork
    printf '\e[?7l'
    fastfetch -c $config
    printf '\e[?7h'
end
