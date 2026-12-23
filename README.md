# Hyprland dotfiles

A soft pink Hyprland desktop built around the [Caelestia shell](https://github.com/caelestia-dots/shell).
Colors come from the wallpaper, or from a fixed pink palette.

![Desktop with clock, date and rabbit](docs/desktop.png)

## Features

- **One color source.** Hyprland, rofi, KDE apps, KDE file dialogs and VS Code follow the wallpaper.
- **Desktop widget** with a clock, the date, the battery and a rabbit that blinks, sways to music and sleeps at night.
- **Screenshot picker** with window detection, resize handles and a floating toolbar.
- **Private sleep and startup.** The desktop blurs and fades out before sleep, and is never shown before the lock screen.
- **Windows as tabs**, and workspace numbers that stay consecutive.
- **Searchable shortcut list** on <kbd>Super</kbd>+<kbd>F1</kbd>.
- **Caelestia patches**: a centered audio visualizer, a dashboard soundwave, a fix for lyrics stuck on
  "Loading lyrics...", and more. The installed package is never modified.

![Shortcut list](docs/shortcuts.png)

## Requirements

Hyprland 0.57 or newer (Lua configuration) and Caelestia shell 2.6. Developed on CachyOS with a 1920×1080 laptop display.

<details>
<summary>Packages on Arch-based systems (some are in the AUR)</summary>

```
hyprland hyprlock hyprpolkitagent hyprland-plugin-hyprbars
caelestia-shell caelestia-cli quickshell-git qt6-m3shapes-git
xdg-desktop-portal-hyprland xdg-desktop-portal-kde kwallet-pam
konsole dolphin spectacle rofi fish fastfetch cava pavucontrol
grim slurp wl-clipboard cliphist gpu-screen-recorder ffmpeg
brightnessctl playerctl wireplumber libnotify network-manager-applet jq
python-gobject python-pillow
ttf-rubik-vf ttf-material-symbols-variable capitaine-cursors
```

</details>

## Installation

```sh
./install.sh --dry-run   # list the changes
./install.sh             # install
```

Existing files are backed up to `~/.hyprland-dotfiles-backup/` before they are replaced.
Then log out and choose **Hyprland** on the login screen.

Things you may want to change first:

| What | Where |
| --- | --- |
| Display name, resolution and scale | `config/hypr/modules/monitors.lua` |
| Terminal, file manager, browser | `config/hypr/modules/programs.lua` |
| Keyboard layout | `config/hypr/modules/input.lua` |
| Shortcuts | `config/hypr/modules/keybinds.lua` |
| Pink palette | `config/caelestia/pink.json` |

### Optional: autologin

The session locks itself immediately after an autologin, and the first unlock also opens KWallet.
For Plasma Login Manager, put this in `/etc/plasmalogin.conf`:

```ini
[Autologin]
User=your-user-name
Session=hyprland
Relogin=false
```

`lock-on-login.sh` recognizes a normal login by the PAM service name `plasmalogin`. With another
login manager, change that name in the script, or every login will be locked once more.

## Main shortcuts

| Keys | Action |
| --- | --- |
| <kbd>Super</kbd> | App launcher |
| <kbd>Ctrl</kbd>+<kbd>Alt</kbd>+<kbd>T</kbd> | Terminal |
| <kbd>Super</kbd>+<kbd>Q</kbd> | Close window |
| <kbd>Super</kbd>+<kbd>G</kbd> | Windows as tabs |
| <kbd>Super</kbd>+<kbd>W</kbd> | Choose a wallpaper from `~/Pictures/Wallpapers` |
| <kbd>Super</kbd>+<kbd>P</kbd> | Pink palette or wallpaper colors |
| <kbd>Print</kbd> | Screenshot |
| <kbd>Super</kbd>+<kbd>Shift</kbd>+<kbd>R</kbd> | Record an area; press again to stop |
| <kbd>Super</kbd>+<kbd>F1</kbd> | All shortcuts |

## Structure

```
config/                     copied to ~/.config
├── hypr/
│   ├── hyprland.lua        entry point, loads modules/
│   ├── modules/            one file per topic
│   ├── quickshell/         desktop widget, screenshot picker, shortcut list, wallpaper tool
│   └── scripts/            locking, screenshots, recording, wallpaper, theme
├── caelestia/
│   ├── apply-colors.py     shares the colors with other apps
│   └── patches/            builds a patched copy of Caelestia at login
├── fastfetch/              terminal greeting and image-to-ASCII tool
└── cava, fish, rofi, xdg-desktop-portal
local/share/applications/   launcher entries for switching the theme
```

Generated files live in `~/.local/state/theme-colors`. If colors look wrong, see `errors.log` there.

### ASCII artwork

The terminal greeting starts with the distribution logo. Create your own artwork from any image:

```sh
ascii picture.png my-art --apply   # create and use
ascii                              # browse saved artwork
```

## Credits

- [Caelestia](https://github.com/caelestia-dots/shell), the shell this setup builds on (GPL-3.0).
  The patches in `config/caelestia/patches` contain short excerpts of its code.
- [Hyprland](https://hypr.land) and [Quickshell](https://quickshell.org).

## License

[GPL-3.0-or-later](LICENSE)
