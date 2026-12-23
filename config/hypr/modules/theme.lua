-- Colors generated from the wallpaper by caelestia/apply-colors.py.
-- Each lookup takes a fallback, so the config also works before the first run.

local state_home = os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")
local ok, colors = pcall(dofile, state_home .. "/theme-colors/hyprland.lua")
if not ok then
    colors = {}
end

local theme = {}

-- Color as an "rgba(rrggbbff)" string.
function theme.rgba(name, fallback)
    return "rgba(" .. (colors[name] or fallback) .. "ff)"
end

-- Color as a 0xffrrggbb number.
function theme.argb(name, fallback)
    return tonumber("ff" .. (colors[name] or fallback), 16)
end

return theme
