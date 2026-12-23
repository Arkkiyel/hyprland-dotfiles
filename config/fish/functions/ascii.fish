function ascii --description 'Browse, create or select the terminal greeting artwork'
    if test (count $argv) -eq 0
        python3 ~/.config/fastfetch/ascii.py --browse
    else
        python3 ~/.config/fastfetch/ascii.py $argv
    end
end
