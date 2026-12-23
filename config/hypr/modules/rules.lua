-- Window and layer rules

---- Fixes ----
hl.window_rule({ name = "ignore-maximize", match = { class = ".*" }, suppress_event = "maximize" })
hl.window_rule({
    name = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

---- Floating windows ----
hl.window_rule({ name = "wallpaper-position", match = { title = "^Adjust wallpaper$" }, float = true, center = true })
hl.window_rule({ name = "volume-control", match = { class = ".*pavucontrol.*" }, float = true })
hl.window_rule({
    name = "screenshot-editor",
    match = { class = "^(org.kde.spectacle)$" },
    float = true,
    center = true,
    size = { 1100, 700 },
})
hl.window_rule({
    name = "file-dialog",
    match = { class = "^(org.freedesktop.impl.portal.desktop.kde)$" },
    float = true,
    center = true,
    size = { 960, 600 },
})

---- Layers ----
hl.layer_rule({ name = "blur-rofi", match = { namespace = "^rofi$" }, blur = true, ignore_alpha = 0.3 })

-- These widgets animate themselves
hl.layer_rule({ name = "self-animated", match = { namespace = "^(screenshot|sleep-blur)$" }, no_anim = true })
