-- Keep workspace numbers consecutive.
-- When a workspace in the middle disappears (say 1 and 3 are left), the later
-- ones move up: 3 becomes 2. Only the number changes; windows stay in place.

local RENUMBER_DELAY_MS = 250
local pending = false

local function renumber()
    pending = false

    local ids = {}
    for _, workspace in ipairs(hl.get_workspaces()) do
        if not workspace.special and workspace.id and workspace.id > 0 then
            ids[#ids + 1] = workspace.id
        end
    end
    table.sort(ids)

    for position, id in ipairs(ids) do
        if id ~= position then
            hl.dispatch(hl.dsp.workspace.change_id({ workspace = id, id = position }))
        end
    end
end

local function schedule_renumber()
    if pending then
        return
    end
    pending = true
    hl.timer(renumber, { timeout = RENUMBER_DELAY_MS, type = "oneshot" })
end

hl.on("workspace.removed", schedule_renumber)
hl.on("workspace.created", schedule_renumber)
