local _, xiv = ...

local binds = {}
xiv.Binds = binds

binds.claims = {}
binds.focusYields = {}
binds.stepped = {}
binds.listeners = {}
binds.pending = false
binds.inFight = false
binds.watching = false
binds.steppedText = ""
binds.owner = CreateFrame("Frame", "AstraPadBindOwner", UIParent)
-- Editor overrides need to go away on the very first combat transition,
-- when normal (insecure) code cannot touch them.
binds.editOwner = CreateFrame("Frame", "AstraPadEditOwner", UIParent, "SecureHandlerBaseTemplate")
binds.FOCUS_KEY = "PADBACK"
binds.FOCUS = "TOGGLEUIFOCUS"

local function manager()
    local shared = rawget(_G, "GamepadSharedUtility")
    if type(shared) ~= "table" then
        return nil
    end
    return shared.InputBindingManager
end

local function visible(frame)
    if type(frame) ~= "table" or type(frame.IsVisible) ~= "function" then
        return false
    end
    local ok, shown = pcall(frame.IsVisible, frame)
    return ok and shown and true or false
end

local function frameControls()
    local mode = rawget(_G, "GamepadMode")
    if type(mode) ~= "table" or type(mode.FrameControlsManager) ~= "table" then
        return nil
    end
    return mode.FrameControlsManager
end

function binds.windowsUp()
    local controls = frameControls()
    if not controls or type(controls.shownFrames) ~= "table" then
        return false
    end
    for _, frame in ipairs(controls.shownFrames) do
        if visible(frame) then
            return true
        end
    end
    return false
end

function binds.stale(set)
    if type(set) ~= "table" or type(set.name) ~= "string" then
        return false
    end
    if string.find(set.name, "^FrameControlsManager") then
        local controls = frameControls()
        if not controls then
            return false
        end
        return not visible(controls.focusedFrame)
    end
    if not string.find(set.name, "^SmartNavigationBindings") then
        return false
    end
    local nav = rawget(_G, "SmartNavigation")
    if type(nav) ~= "table" then
        return false
    end
    local info = nav.activeInfo
    local frame = type(info) == "table" and info.frame or nil
    return not visible(frame)
end

function binds.gameKeys()
    local keys = {}
    local stack = manager()
    if type(stack) ~= "table" or type(stack.bindingSetStack) ~= "table" then
        return keys
    end
    for _, set in ipairs(stack.bindingSetStack) do
        if type(set) == "table" and not set.treatBindsAsCore and type(set.bindings) == "table" and not binds.stale(set) then
            for key, binding in pairs(set.bindings) do
                if binding ~= nil and type(key) == "string" then
                    keys[xiv.Pad.baseKey(key)] = set.name or true
                end
            end
        end
    end
    return keys
end

-- Stage related overrides together. A commit clears and rebuilds both
-- owners, so publishing half of an editor change wastes a complete pass.
function binds.setClaim(name, keys, fight, calm, command, force)
    binds.claims[name] = keys and { keys = keys, fight = fight and true or false, calm = calm and true or false, command = command and true or false,
        force = force and true or false }
end

function binds.claim(...)
    binds.setClaim(...)
    return binds.commit()
end

function binds.yieldFocus(name)
    binds.focusYields[name] = true
end

function binds.release(name, paired)
    if not binds.claims[name] and not binds.claims[paired] then
        return true
    end
    binds.claims[name] = nil
    if paired then binds.claims[paired] = nil end
    return binds.commit()
end

function binds.onCommit(fn, last)
    if last then
        binds.finalize = fn
    else
        binds.listeners[#binds.listeners + 1] = fn
    end
end

local function sortedNames()
    local names = {}
    for name in pairs(binds.claims) do
        names[#names + 1] = name
    end
    table.sort(names, function(a, b)
        local forceA = binds.claims[a].force
        local forceB = binds.claims[b].force
        if forceA ~= forceB then
            return forceB
        end
        return a < b
    end)
    return names
end

function binds.commit()
    if InCombatLockdown() then
        binds.pending = true
        return false
    end
    binds.pending = false
    ClearOverrideBindings(binds.owner)
    ClearOverrideBindings(binds.editOwner)
    local game = binds.gameKeys()
    local focus = binds.windowsUp()
    binds.observedKeys, binds.observedFocus = game, focus
    binds.observedBook = xiv.CrossbarEdit and xiv.CrossbarEdit.bookReady()
    binds.observedWheel = xiv.ClassWheels and xiv.Crossbar.enabled and xiv.ClassWheels.current() or nil
    binds.stepped = {}
    for _, name in ipairs(sortedNames()) do
        local claim = binds.claims[name]
        local temporary = name == "xhb-edit" or name == "xhb-edit-triggers" or name == "xhb-options"
        local receiver = temporary and binds.editOwner or binds.owner
        local keys = claim.keys
        if claim.calm and binds.inFight then
            keys = {}
        end
        local yields = focus and binds.focusYields[name]
        for key, target in pairs(keys) do
            local owner = game[xiv.Pad.baseKey(key)]
            if owner == nil and yields and key == binds.FOCUS_KEY then
                owner = binds.FOCUS
            end
            if owner ~= nil and not claim.force and not (binds.inFight and claim.fight) then
                binds.stepped[key] = owner
            elseif claim.command then
                binds.stepped[key] = nil
                SetOverrideBinding(receiver, true, key, target)
            else
                binds.stepped[key] = nil
                SetOverrideBindingClick(receiver, true, key, target, "LeftButton")
            end
        end
    end
    local stepped = {}
    for key, owner in pairs(binds.stepped) do
        stepped[#stepped + 1] = key .. ">" .. tostring(owner)
    end
    table.sort(stepped)
    local text = table.concat(stepped, " ")
    if text ~= binds.steppedText then
        binds.steppedText = text
        xiv.Log.add("stepped", text)
    end
    -- The held bar has priority over the editor and temporary party keys.
    -- Tell the listeners it will be reasserted once, after their changes.
    for _, fn in ipairs(binds.listeners) do
        pcall(fn, game, binds.finalize ~= nil)
    end
    if binds.finalize then pcall(binds.finalize, game) end
    return true
end

-- Never hook the game's input stack or focus transitions. The same calls
-- synchronously rebuild protected action bars and choose an interact target.
-- Observe only the keys relevant to yielding input, outside combat.
local function sameKeys(a, b)
    if not b then return false end
    for key, owner in pairs(a) do
        if b[key] ~= owner then return false end
    end
    for key in pairs(b) do
        if a[key] == nil then return false end
    end
    return true
end

function binds.observe()
    local wheel
    if xiv.ClassWheels and xiv.Crossbar.enabled then wheel = xiv.ClassWheels.observe() end
    if InCombatLockdown() or binds.inFight then return end
    if xiv.Crossbar and xiv.Crossbar.enabled then xiv.Crossbar.hideNative(true) end
    if wheel ~= binds.observedWheel or not sameKeys(binds.gameKeys(), binds.observedKeys)
        or binds.windowsUp() ~= binds.observedFocus
        or (xiv.CrossbarEdit and xiv.CrossbarEdit.bookReady()) ~= binds.observedBook then
        binds.commit()
    end
end

function binds.watch()
    if binds.watching then return end
    binds.watching = true
    local elapsed = 0
    binds.owner:SetScript("OnUpdate", function(_, dt)
        elapsed = elapsed + dt
        if elapsed < 0.05 then return end
        elapsed = 0
        binds.observe()
    end)
end

function binds.describe()
    local stepped = {}
    for key, owner in pairs(binds.stepped or {}) do
        stepped[#stepped + 1] = key .. " (" .. tostring(owner) .. ")"
    end
    table.sort(stepped)
    if #stepped == 0 then
        return "no keys left to game windows"
    end
    return "left to game windows: " .. table.concat(stepped, ", ")
end

xiv.on("PLAYER_LOGIN", function()
    binds.watch()
    binds.commit()
end)

xiv.on("PLAYER_REGEN_DISABLED", function()
    binds.inFight = true
    binds.commit()
end)

xiv.on("PLAYER_REGEN_ENABLED", function()
    binds.inFight = false
    binds.commit()
end)
