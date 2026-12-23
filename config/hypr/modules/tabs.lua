-- Windows as tabs (Hyprland groups)

local theme = require("modules.theme")

hl.config({
    group = {
        auto_group = true, -- new windows open as a tab of the focused group
        col = {
            border_active = theme.rgba("primaryContainer", "ffb0cc"),
            border_inactive = theme.rgba("surfaceContainerHighest", "ffd9e8"),
        },
        groupbar = {
            enabled = true,
            font_family = "Rubik",
            font_size = 12,
            height = 26,
            gradients = true,
            indicator_height = 0,
            gradient_rounding = 12,
            gradient_round_only_edges = false,
            gaps_in = 5,
            gaps_out = 5,
            text_color = theme.argb("onPrimary", "ffffff"),
            text_color_inactive = theme.argb("onSecondaryContainer", "7a4560"),
            col = {
                active = theme.rgba("primary", "ee6f9f"),
                inactive = theme.rgba("secondaryContainer", "ffdfeb"),
            },
            middle_click_close = true,
        },
    },
})

-- Turn every tiled window of the workspace into tabs, or split them again.
local function toggle_tabs()
    local active = hl.get_active_window()
    if not active then
        return
    end

    if active.group then
        hl.dispatch(hl.dsp.group.toggle())
        hl.dispatch(hl.dsp.focus({ window = active }))
        return
    end

    local others = {}
    for _, window in ipairs(hl.get_workspace_windows(active.workspace)) do
        if window.address ~= active.address and not window.floating and not window.group then
            others[#others + 1] = window
        end
    end

    hl.dispatch(hl.dsp.group.toggle())
    if active.group then
        for _, window in ipairs(others) do
            active.group:add(window)
        end
    end
    hl.dispatch(hl.dsp.focus({ window = active }))
end

hl.bind("SUPER + G", toggle_tabs)
hl.bind("ALT + grave", hl.dsp.group.next())
hl.bind("ALT + SHIFT + grave", hl.dsp.group.prev())
