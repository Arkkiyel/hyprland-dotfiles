-- Environment variables and programs started with the session

local programs = require("modules.programs")

hl.env("XCURSOR_THEME", "capitaine-cursors")
hl.env("XCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORMTHEME", "kde")
hl.env("LANGUAGE", "en_US")

hl.on("hyprland.start", function()
    -- Keep the screen off until the session is locked, so the desktop never
    -- flashes after autologin. lock-on-login.sh turns it back on.
    hl.animation({ leaf = "fadeDpms", enabled = false })
    hl.dispatch(hl.dsp.dpms({ action = "off" }))
    hl.exec_cmd(programs.scripts .. "/lock-on-login.sh")

    -- Lock before the laptop goes to sleep
    hl.exec_cmd(programs.scripts .. "/lock-before-sleep.py")

    -- Bar, launcher, notifications, wallpaper and lock screen
    hl.exec_cmd("python3 -I " .. programs.caelestia .. "/patches/build.py; caelestia shell -d")

    -- Clock and rabbit shown on empty workspaces
    hl.exec_cmd("qs -n -d -p " .. programs.widgets .. "/desktop-widget.qml")

    -- Password prompts
    hl.exec_cmd("/usr/lib/hyprpolkitagent/hyprpolkitagent")

    -- KDE file dialogs with wallpaper colors, without touching the Plasma theme
    hl.exec_cmd("XDG_CONFIG_HOME=${XDG_STATE_HOME:-$HOME/.local/state}/theme-colors/kde exec /usr/lib/xdg-desktop-portal-kde")

    hl.exec_cmd("nm-applet --indicator")

    -- Clicking a notification focuses the window that sent it
    hl.exec_cmd(programs.scripts .. "/notification-focus.py")

    -- Clipboard history
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
end)
