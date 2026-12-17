local _, xiv = ...

local log = {}
xiv.Log = log

log.SIZE = 4000
log.SHOWN = 20

log.store = nil

-- Only keep the first and latest function names, plus a count. No stack,
-- unit information, UI changes or chat work in the blocked-action handler.
local function blocked(event, addon, operation)
    if xiv.isSecret(addon) or addon ~= xiv.NAME or xiv.isSecret(operation) then return end
    if type(operation) ~= "string" then return end
    operation = operation:sub(1, 140):gsub("[%c|]", "")
    if not log.blocked then
        log.blocked = { version = xiv.VERSION, first = operation, count = 0 }
        xiv.charDB().lastBlocked = log.blocked
    end
    local entry = log.blocked
    entry.last, entry.event, entry.count = operation, event, entry.count + 1
end

xiv.on("ADDON_ACTION_BLOCKED", blocked)
xiv.on("ADDON_ACTION_FORBIDDEN", blocked)

function log.blockedSummary()
    local entry = log.blocked or xiv.charDB().lastBlocked
    if type(entry) ~= "table" or type(entry.last) ~= "string" or type(entry.first) ~= "string" then
        return "No blocked actions recorded for AstraPad."
    end
    local when = log.blocked and "This session" or "Earlier session"
    local first = entry.first ~= entry.last and (", first "..entry.first) or ""
    return when.." (v"..tostring(entry.version)..")  "..tostring(entry.count)
        .." blocked, latest "..entry.last..first.."."
end

function log.open()
    local store = rawget(_G, "AstraPadLog")
    if type(store) ~= "table" or store.size ~= log.SIZE then
        store = { size = log.SIZE, head = 0, t = {}, k = {}, v = {} }
        AstraPadLog = store
    end
    log.store = store
end

function log.add(kind, value)
    local store = log.store
    if not store or not xiv.setting("eventLog") then
        return
    end
    local head = store.head % log.SIZE + 1
    store.head = head
    store.t[head] = math.floor(GetTime() * 1000 + 0.5) / 1000
    store.k[head] = kind
    store.v[head] = value
end

function log.held()
    local state = C_GamePad.GetDeviceMappedState()
    if not state then
        return "no pad"
    end
    local down = {}
    for index, on in pairs(state.buttons) do
        if on then
            down[#down + 1] = index
        end
    end
    table.sort(down)
    return "buttons " .. table.concat(down, ",")
end

function log.mods()
    return (IsShiftKeyDown() and "S" or "-") .. (IsControlKeyDown() and "C" or "-") .. (IsAltKeyDown() and "A" or "-")
end

function log.clear()
    local store = log.store
    store.head = 0
    store.t, store.k, store.v = {}, {}, {}
end

function log.show(count)
    local store = log.store
    for back = count - 1, 0, -1 do
        local index = (store.head - back - 1) % log.SIZE + 1
        local kind = store.k[index]
        if kind then
            local value = store.v[index]
            print(string.format("%.3f %s %s", store.t[index], kind, value == nil and "" or tostring(value)))
        end
    end
end

xiv.onLoad(function()
    log.open()
    log.add("session", date("%Y-%m-%d %H:%M:%S") .. " build " .. select(1, GetBuildInfo()))
end)

xiv.on("PLAYER_REGEN_DISABLED", function()
    log.add("combat", "start")
end)

xiv.on("PLAYER_REGEN_ENABLED", function()
    log.add("combat", "end")
end)

log.form = nil

xiv.on("UPDATE_SHAPESHIFT_FORM", function()
    local index = GetShapeshiftForm()
    if index == log.form then
        return
    end
    log.form = index
    local spell = nil
    if index and index > 0 then
        local _, _, _, spellID = GetShapeshiftFormInfo(index)
        spell = spellID and xiv.ask(C_Spell.GetSpellName, spellID)
    end
    log.add("form", tostring(index) .. " " .. tostring(spell))
end)
