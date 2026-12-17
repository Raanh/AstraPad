local _, xiv = ...

local pad = {}
xiv.Pad = pad

pad.SLOT_KEYS = { "PADDUP", "PADDLEFT", "PADDRIGHT", "PADDDOWN", "PAD4", "PAD3", "PAD2", "PAD1" }
pad.TRIGGER_FIELDS = { "LEFT_TRIGGER", "RIGHT_TRIGGER" }
pad.MOVE_STICK = {
    { key = "PADLSTICKUP", angle = 0, x = 0, y = 1 },
    { key = "PADLSTICKRIGHT", angle = 90, x = 1, y = 0 },
    { key = "PADLSTICKLEFT", angle = 90, x = -1, y = 0 },
    { key = "PADLSTICKDOWN", angle = 180, x = 0, y = -1 },
}
pad.MOVE_KEYS = {}
for _, direction in ipairs(pad.MOVE_STICK) do
    pad.MOVE_KEYS[direction.key] = true
end
pad.EMULATE = {
    { cvar = "GamePadEmulateAlt", prefix = "ALT" },
    { cvar = "GamePadEmulateCtrl", prefix = "CTRL" },
    { cvar = "GamePadEmulateShift", prefix = "SHIFT" },
}
pad.ORDER = { ALT = 1, CTRL = 2, SHIFT = 3 }
pad.ALL_PREFIXES = { "", "SHIFT-", "CTRL-", "ALT-", "CTRL-SHIFT-", "ALT-SHIFT-", "ALT-CTRL-", "ALT-CTRL-SHIFT-" }
-- These are display styles only. PAD1..4 and SLOT_KEYS stay in WoW order.
pad.HINT_STYLES = { letters = "Letters", shapes = "Shapes", nintendo = "Nintendo", generic = "Generic" }
pad.STYLE_NAMES = { Letters = "Xbox", Shapes = "PlayStation", Nintendo = "Nintendo", Generic = "Generic" }
pad.indexCache = {}

local function readCVar(name)
    if C_CVar and C_CVar.GetCVar then
        local ok, value = pcall(C_CVar.GetCVar, name)
        if ok then
            return value
        end
        return nil
    end
    local ok, value = pcall(GetCVar, name)
    if ok then
        return value
    end
    return nil
end

function pad.modifierOf(key)
    for _, entry in ipairs(pad.EMULATE) do
        if readCVar(entry.cvar) == key then
            return entry.prefix
        end
    end
    return nil
end

local function variantKey(entry)
    local key = readCVar(entry.cvar)
    if key and key ~= "" and (key == pad.LEFT_TRIGGER or key == pad.RIGHT_TRIGGER or key == xiv.Controls.L1) then
        return key
    end
end

function pad.modifierMap()
    local keys = {}
    for i, entry in ipairs(pad.EMULATE) do
        keys[i] = variantKey(entry) or ""
    end
    return table.concat(keys, "|")
end

function pad.prefixes()
    -- Add each emulated modifier to every existing combination in WoW's
    -- ALT-CTRL-SHIFT order. LB modifies the key sent to a held bar or
    -- shoulder shortcut, but must never activate a trigger state by itself.
    local list = { "" }
    for _, entry in ipairs(pad.EMULATE) do
        if variantKey(entry) then
            for i = 1, #list do
                list[#list + 1] = list[i] .. entry.prefix .. "-"
            end
        end
    end
    return list
end

function pad.variants(key)
    local out = {}
    for _, prefix in ipairs(pad.prefixes()) do
        out[#out + 1] = prefix .. key
    end
    return out
end

function pad.allVariants(key)
    local out = {}
    for _, prefix in ipairs(pad.ALL_PREFIXES) do
        out[#out + 1] = prefix .. key
    end
    return out
end

function pad.modsDriver()
    local left = pad.modifierOf(pad.LEFT_TRIGGER)
    local right = pad.modifierOf(pad.RIGHT_TRIGGER)
    if left and right and left == right then
        return "none"
    end
    local l = left and ("mod:" .. string.lower(left)) or nil
    local r = right and ("mod:" .. string.lower(right)) or nil
    if l and r then
        return "[" .. l .. "," .. r .. "] LR; [" .. l .. "] L; [" .. r .. "] R; none"
    end
    if l then
        return "[" .. l .. "] L; none"
    end
    if r then
        return "[" .. r .. "] R; none"
    end
    return "none"
end

function pad.baseKey(key)
    local base = string.gsub(key, "^.*%-", "")
    return base
end

pad.MODIFIER_KEYS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, LMETA = true, RMETA = true }
pad.MOD_NAMES = { ALT = "Alt", CTRL = "Ctrl", SHIFT = "Shift" }
pad.NAMES = {
    Letters = {
        PAD1 = "A", PAD2 = "B", PAD3 = "X", PAD4 = "Y", PADLSHOULDER = "LB", PADRSHOULDER = "RB",
        PADLTRIGGER = "LT", PADRTRIGGER = "RT", PADBACK = "Back", PADFORWARD = "Start", PADLSTICK = "L3", PADRSTICK = "R3",
    },
    Shapes = {
        PAD1 = "Cross", PAD2 = "Circle", PAD3 = "Square", PAD4 = "Triangle", PADLSHOULDER = "L1", PADRSHOULDER = "R1",
        PADLTRIGGER = "L2", PADRTRIGGER = "R2", PADBACK = "Touchpad", PADFORWARD = "Options", PADLSTICK = "L3", PADRSTICK = "R3",
    },
    Nintendo = {
        PAD1 = "B", PAD2 = "A", PAD3 = "Y", PAD4 = "X", PADLSHOULDER = "L", PADRSHOULDER = "R",
        PADLTRIGGER = "ZL", PADRTRIGGER = "ZR", PADBACK = "-", PADFORWARD = "+", PADLSTICK = "L3", PADRSTICK = "R3",
    },
    Generic = {
        PAD1 = "South", PAD2 = "East", PAD3 = "West", PAD4 = "North", PADLSHOULDER = "LB", PADRSHOULDER = "RB",
        PADLTRIGGER = "LT", PADRTRIGGER = "RT", PADBACK = "Back", PADFORWARD = "Start", PADLSTICK = "L3", PADRSTICK = "R3",
    },
    common = {
        PADDUP = "D-pad up", PADDDOWN = "D-pad down", PADDLEFT = "D-pad left", PADDRIGHT = "D-pad right",
        PADSYSTEM = "Guide", PADSOCIAL = "Share", PADPADDLE1 = "Paddle 1", PADPADDLE2 = "Paddle 2",
        PADPADDLE3 = "Paddle 3", PADPADDLE4 = "Paddle 4",
    },
}

local detected, pending
local function detect()
    local api = C_GamePad
    if not api then return end
    local id = xiv.ask(api.GetActiveDeviceID)
    local state = id and xiv.ask(api.GetDeviceMappedState, id)
    if type(state) ~= "table" then state = xiv.ask(api.GetDeviceMappedState) end
    if type(state) ~= "table" then return end
    local format, name = state.labelStyle, state.name
    if xiv.isSecret(format) or type(format) ~= "string" then format = "" end
    if xiv.isSecret(name) or type(name) ~= "string" then name = "" end
    format, name = format:lower(), name:lower()
    if format == "shapes" or format == "playstation" then return "Shapes" end
    if format == "nintendo" then return "Nintendo" end
    -- Some drivers present only a generic mapping. Use explicit family
    -- names when available. "Wireless Controller" by itself is ambiguous.
    if name:find("dualsense") or name:find("dualshock") or name:find("playstation") then return "Shapes" end
    if name:find("nintendo") or name:find("switch pro") or name:find("joy%-con") then return "Nintendo" end
    if format == "letters" or name:find("steam") or name:find("xbox") or name:find("xinput") then return "Letters" end
    if format ~= "" or name ~= "" then return "Generic" end
end

function pad.style()
    local chosen = pad.HINT_STYLES[xiv.setting("buttonHints")]
    if chosen then return chosen end
    if not detected then detected = detect() or "Letters" end
    return detected
end

function pad.labelStatus()
    local manual = pad.HINT_STYLES[xiv.setting("buttonHints")]
    return (manual and "Manual" or "Auto") .. " / " .. pad.STYLE_NAMES[pad.style()]
end

-- Avoid querying mapped state on every action icon or touching bindings
-- while a different controller is chosen. Only refresh drawn controls.
function pad.refreshHints(force, source)
    if InCombatLockdown() then pending = true return end
    if not force and pad.HINT_STYLES[xiv.setting("buttonHints")] then return end
    local previous = detected
    detected = detect() or detected or "Letters"
    if not force and previous == detected then return end
    local view, edit = xiv.CrossbarView, xiv.CrossbarEdit
    if view and view.root then
        view.refresh()
        if edit and edit.refresh then edit.refresh() end
    end
    -- The setting's own handler repaints the compass or embedded page.
    if source and source == xiv.Options then return end
    if xiv.Options and xiv.Options.open then xiv.OptionsView.draw() end
    if xiv.Integration and xiv.Integration.refreshLabels then xiv.Integration.refreshLabels() end
end

function pad.isPadKey(key)
    return type(key) == "string" and string.find(key, "^PAD") ~= nil
end

function pad.split(binding)
    local mods = {}
    local base = binding or ""
    while true do
        local mod, rest = string.match(base, "^(%u+)%-(.+)$")
        if not mod or not pad.ORDER[mod] then
            break
        end
        mods[#mods + 1] = mod
        base = rest
    end
    return mods, base
end

function pad.emulatedBy(mod)
    for _, entry in ipairs(pad.EMULATE) do
        if entry.prefix == mod then
            local key = readCVar(entry.cvar)
            if pad.isPadKey(key) then
                return key
            end
        end
    end
    return nil
end

function pad.chord(key)
    local parts = {}
    if IsAltKeyDown() then
        parts[#parts + 1] = "ALT"
    end
    if IsControlKeyDown() then
        parts[#parts + 1] = "CTRL"
    end
    if IsShiftKeyDown() then
        parts[#parts + 1] = "SHIFT"
    end
    parts[#parts + 1] = key
    return table.concat(parts, "-")
end

function pad.keyName(key, style)
    local names = pad.NAMES[style or pad.style()] or pad.NAMES.Letters
    if names[key] then
        return names[key]
    end
    if pad.NAMES.common[key] then
        return pad.NAMES.common[key]
    end
    local text = rawget(_G, "GetBindingText")
    if type(text) == "function" then
        local ok, name = pcall(text, key)
        if ok and type(name) == "string" and name ~= "" and not string.find(name, "|") then
            return name
        end
    end
    return key
end

-- Only expand explicit controller tokens. X/Y coordinates, X1/X2 extra
-- bars, and the window close button are unrelated to the controller.
function pad.prompt(text)
    local style = pad.style()
    return (text:gsub("{(PAD[%u%d]+)}", function(key) return pad.keyName(key, style) end))
end

function pad.parts(binding)
    local mods, base = pad.split(binding)
    local out = {}
    local padBase = pad.isPadKey(base)
    for _, mod in ipairs(mods) do
        local key = padBase and pad.emulatedBy(mod) or nil
        if key then
            out[#out + 1] = { key = key }
        else
            out[#out + 1] = { text = pad.MOD_NAMES[mod] or mod }
        end
    end
    if padBase then
        out[#out + 1] = { key = base }
    else
        out[#out + 1] = { text = pad.keyName(base) }
    end
    return out
end

function pad.describe(binding, style)
    if type(binding) ~= "string" or binding == "" then
        return "Not set"
    end
    local names = {}
    for _, part in ipairs(pad.parts(binding)) do
        names[#names + 1] = part.text or pad.keyName(part.key, style)
    end
    return table.concat(names, " + ")
end

function pad.index(key)
    local known = pad.indexCache[key]
    if known then
        return known
    end
    if not (C_GamePad and C_GamePad.ButtonBindingToIndex) then
        return nil
    end
    local ok, index = pcall(C_GamePad.ButtonBindingToIndex, key)
    index = ok and tonumber(index) or nil
    if not index or index < 0 then
        return nil
    end
    index = math.floor(index) + 1
    pad.indexCache[key] = index
    return index
end

function pad.forget()
    pad.indexCache = {}
end

function pad.status()
    local left = pad.modifierOf(pad.LEFT_TRIGGER) or "none"
    local right = pad.modifierOf(pad.RIGHT_TRIGGER) or "none"
    local lt, rt = pad.keyName(pad.LEFT_TRIGGER), pad.keyName(pad.RIGHT_TRIGGER)
    return lt .. " acts as " .. left .. ", " .. rt .. " as " .. right .. ". " .. lt .. " is button "
        .. tostring(pad.index(pad.LEFT_TRIGGER)) .. ", " .. rt .. " is button " .. tostring(pad.index(pad.RIGHT_TRIGGER))
end

function pad.isSlotKey(key)
    for _, slot in ipairs(pad.SLOT_KEYS) do
        if slot == key then
            return true
        end
    end
    return false
end

function pad.load()
    for _, action in ipairs(xiv.Actions.LIST) do
        if action.pad then
            pad[action.pad] = xiv.Controls.padKey(action)
        end
    end
    pad.forget()
end

pad.load()

xiv.onLoad(pad.load)

xiv.on("PLAYER_ENTERING_WORLD", function() pad.refreshHints() end)
local function deviceChanged()
    pad.forget()
    pad.refreshHints()
end
for _, event in ipairs({"GAME_PAD_CONNECTED", "GAME_PAD_DISCONNECTED", "GAME_PAD_CONFIGS_CHANGED", "GAME_PAD_ACTIVE_CHANGED"}) do
    xiv.on(event, deviceChanged)
end
xiv.on("PLAYER_REGEN_ENABLED", function()
    if pending then pending = nil pad.refreshHints() end
end)
