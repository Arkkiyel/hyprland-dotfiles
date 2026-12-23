-- Title bar with a close button (hyprbars plugin).
-- Skipped when the plugin is not loaded, so the desktop still works without it.

if not (hl.plugin and hl.plugin.hyprbars) then
    return
end

local theme = require("modules.theme")

hl.config({
    plugin = {
        hyprbars = {
            bar_height = 30,
            bar_color = theme.rgba("surfaceContainer", "ffe9f1"),
            ["col.text"] = theme.rgba("onSurface", "4a2c3a"),
            bar_text_font = "Rubik",
            bar_text_size = 11,
            bar_text_weight = "medium",
            bar_text_align = "left",
            bar_padding = 12,
            bar_button_padding = 8,
            bar_part_of_window = true,
            bar_precedence_over_border = true,
            on_double_click = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']],
        },
    },
})

hl.plugin.hyprbars.add_button({
    bg_color = theme.rgba("primary", "cf4f82"),
    fg_color = theme.rgba("onPrimary", "ffffff"),
    size = 18,
    icon = "✕",
    action = "hyprctl dispatch 'hl.dsp.window.close()'",
})

-- Apps that already have their own close button, and dialogs
local without_bar = {
    "firefox",
    "code-oss",
    "org.quickshell",
    "org.kde.dolphin",
    "org.kde.konsole",
    "org.kde.gwenview",
    "hyprpolkitagent",
    "hyprland-dialog",
    "org.freedesktop.impl.portal.desktop.kde",
}
hl.window_rule({
    name = "no-title-bar",
    match = { class = "^(" .. table.concat(without_bar, "|") .. ")$" },
    ["hyprbars:no_bar"] = true,
})
