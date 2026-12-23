-- Gaps, borders, blur, shadows and animations

local theme = require("modules.theme")

-- The background stays black until lock-on-login.sh creates this marker,
-- which avoids a bright flash during startup.
local function session_started()
    local marker = io.open((os.getenv("XDG_RUNTIME_DIR") or "") .. "/hypr-started")
    if marker then
        marker:close()
    end
    return marker ~= nil
end

local background = session_started() and theme.argb("surface", "ffe6f0") or 0xff000000

hl.config({
    general = {
        gaps_in = 6,
        gaps_out = 14,
        border_size = 2,
        col = {
            active_border = theme.rgba("primaryContainer", "ffb0cc"),
            inactive_border = theme.rgba("surfaceContainerHighest", "ffd9e8"),
        },
        resize_on_border = true,
        layout = "dwindle",
    },
    decoration = {
        rounding = 18,
        active_opacity = 1.0,
        inactive_opacity = 1.0,
        shadow = { enabled = true, range = 10, render_power = 3, color = 0x22000000 },
        blur = { enabled = true, size = 6, passes = 2, vibrancy = 0.17 },
    },
    animations = { enabled = true },
    dwindle = { preserve_split = true },
    misc = {
        focus_on_activate = true,
        key_press_enables_dpms = true,
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        background_color = background,
    },
})

---- Animations ----
hl.curve("bounce", { type = "bezier", points = { { 0.34, 1.4 }, { 0.64, 1 } } })
hl.curve("smooth", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("fade", { type = "bezier", points = { { 0.45, 0 }, { 0.55, 1 } } })

hl.animation({ leaf = "windows", enabled = true, speed = 4, bezier = "bounce", style = "popin 80%" })
hl.animation({ leaf = "border", enabled = true, speed = 5, bezier = "smooth" })
hl.animation({ leaf = "fade", enabled = true, speed = 3, bezier = "smooth" })
hl.animation({ leaf = "layers", enabled = true, speed = 3, bezier = "smooth", style = "fade" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "smooth", style = "slide" })

-- Screen fading out and in. Keep FADE_SECONDS in lock-before-sleep.py slightly longer.
hl.animation({ leaf = "fadeDpms", enabled = true, speed = 7, bezier = "fade" })
