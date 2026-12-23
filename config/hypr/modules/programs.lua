-- Default programs and paths shared by the other modules.

local config_dir = os.getenv("HOME") .. "/.config"

return {
    terminal = "konsole",
    file_manager = "dolphin",
    browser = "firefox",
    scripts = config_dir .. "/hypr/scripts",
    widgets = config_dir .. "/hypr/quickshell",
    caelestia = config_dir .. "/caelestia",
}
