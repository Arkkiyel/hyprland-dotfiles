-- Keyboard and mouse shortcuts.
-- The list shown by Super+F1 is in quickshell/shortcuts.qml; keep both in sync.

local programs = require("modules.programs")

local MOD = "SUPER"

-- Run a command.
local function run(keys, command, options)
    hl.bind(keys, hl.dsp.exec_cmd(command), options)
end

-- Run one of the scripts in scripts/.
local function script(keys, command, options)
    run(keys, programs.scripts .. "/" .. command, options)
end

-- Trigger an action of the Caelestia shell.
local function shell(keys, action, options)
    hl.bind(keys, hl.dsp.global("caelestia:" .. action), options)
end

---- Apps ----
run(MOD .. " + Return", programs.terminal)
run("CTRL + ALT + T", programs.terminal)
run(MOD .. " + E", programs.file_manager)
run(MOD .. " + B", programs.browser)
shell(MOD .. " + SUPER_L", "launcher", { release = true }) -- Super on its own
shell(MOD .. " + R", "launcher")
shell(MOD .. " + Space", "launcher")
run("ALT + F2", "rofi -show run")

---- Desktop ----
shell(MOD .. " + D", "dashboard")
shell(MOD .. " + N", "sidebar")
script(MOD .. " + V", "clipboard.sh")
script(MOD .. " + W", "pick-wallpaper.sh")
script(MOD .. " + SHIFT + W", "wallpaper.sh --adjust")
script(MOD .. " + P", "theme.sh") -- pink <-> follow wallpaper
script(MOD .. " + F1", "shortcuts.sh")

---- Session ----
shell(MOD .. " + L", "lock")
shell("CTRL + ALT + L", "lock")
shell(MOD .. " + Escape", "session")
shell("CTRL + ALT + Delete", "session")
hl.bind(MOD .. " + M", hl.dsp.exit())

---- Screenshots and recording ----
script("Print", "screenshot.sh area")
script(MOD .. " + SHIFT + S", "screenshot.sh area")
script("SHIFT + Print", "screenshot.sh screen")
script(MOD .. " + Print", "screenshot.sh window")
script(MOD .. " + SHIFT + R", "record.sh area") -- press again to stop
script(MOD .. " + ALT + R", "record.sh screen")

---- Windows ----
hl.bind(MOD .. " + Q", hl.dsp.window.close())
hl.bind("ALT + F4", hl.dsp.window.close())
hl.bind(MOD .. " + F", hl.dsp.window.fullscreen({ action = "toggle" }))
hl.bind(MOD .. " + T", hl.dsp.window.float({ action = "toggle" }))
hl.bind(MOD .. " + J", hl.dsp.layout("togglesplit"))
run(MOD .. " + Tab", "rofi -show window")
hl.bind("ALT + Tab", function()
    hl.dispatch(hl.dsp.window.cycle_next())
    hl.dispatch(hl.dsp.window.bring_to_top())
end)

for _, direction in ipairs({ "left", "right", "up", "down" }) do
    hl.bind(MOD .. " + " .. direction, hl.dsp.focus({ direction = direction }))
    hl.bind(MOD .. " + SHIFT + " .. direction, hl.dsp.window.move({ direction = direction }))
end

hl.bind(MOD .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(MOD .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

---- Workspaces ----
for workspace = 1, 10 do
    local key = workspace % 10 -- workspace 10 is on the 0 key
    hl.bind(MOD .. " + " .. key, hl.dsp.focus({ workspace = workspace }))
    hl.bind(MOD .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = workspace }))
end

hl.bind("CTRL + ALT + right", hl.dsp.focus({ workspace = "r+1" }))
hl.bind("CTRL + ALT + left", hl.dsp.focus({ workspace = "r-1" }))
hl.bind(MOD .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(MOD .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

---- Media keys ----
local while_locked = { locked = true }
local while_held = { locked = true, repeating = true }

run("XF86AudioRaiseVolume", "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+", while_held)
run("XF86AudioLowerVolume", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", while_held)
run("XF86AudioMute", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", while_locked)
run("XF86AudioMicMute", "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle", while_locked)
shell("XF86MonBrightnessUp", "brightnessUp", while_held)
shell("XF86MonBrightnessDown", "brightnessDown", while_held)
run("XF86AudioNext", "playerctl next", while_locked)
run("XF86AudioPrev", "playerctl previous", while_locked)
run("XF86AudioPlay", "playerctl play-pause", while_locked)
run("XF86AudioPause", "playerctl play-pause", while_locked)
