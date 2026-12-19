-- Run lua tests/editor.lua from the project root using Lua 5.1.
-- Exercises the shipped editor and its button handlers. Action slots, WoW
-- frames and the cursor stay in memory. Verify hardware bindings in game.
local function noop() end
local callbacks, claims, actions = {}, {}, {}
local combat, cursor, warning = false, nil, nil
local mode = "L"
local settings = { xhbEdit = true, xhbPlaceEdit = true }

-- Stub only the drawing operations the controller editor needs.
local Region = {
    RegisterForClicks = noop, SetAllPoints = noop, SetPoint = noop,
    ClearAllPoints = noop, SetColorTexture = noop, SetTexCoord = noop,
    SetTexture = noop, SetGradient = noop, AddMaskTexture = noop,
    SetFrameLevel = noop, SetFrameStrata = noop, SetFont = noop,
    SetTextColor = noop, SetShadowColor = noop, SetShadowOffset = noop,
    SetJustifyH = noop, SetSpacing = noop,
}
Region.__index = Region
local function region()
    return setmetatable({ shown = true, scripts = {}, text = "", alpha = 1 }, Region)
end
Region.CreateTexture, Region.CreateMaskTexture, Region.CreateFontString = region, region, region
function Region:SetScript(key, value) self.scripts[key] = value end
function Region:SetText(text) self.text = text end
function Region:GetStringWidth() return #self.text * 6 end
function Region:Show() self.shown = true end
function Region:Hide() self.shown = false end
function Region:SetShown(value) self.shown = value end
function Region:IsShown() return self.shown end
function Region:SetAlpha(value) self.alpha = value end
function Region:GetAlpha() return self.alpha end
function Region:SetSize(width, height) assert(width > 0 and height > 0) end
function CreateFrame(_, name)
    local frame = region()
    if name then
        assert(not _G[name], "Duplicate frame " .. name)
        _G[name] = frame
    end
    return frame
end
UIParent = region()
function CreateColor(...) return {...} end
function InCombatLockdown() return combat end
function ClearCursor() cursor = nil end
function GetCursorInfo() return cursor end
function SecureHandlerExecute() assert(not combat, "Insecure update in combat") end
local header = {}
function header:SetAttribute(key, value)
    assert(not combat, "Attribute write in combat")
    self[key] = value
end
function header:GetAttribute(key) return self[key] end

local app = {
    MEDIA = "Media", say = function(text) warning = text end, Log = { add = noop },
    setting = function(key) return settings[key] end,
    onLoad = function(fn) callbacks.load = fn end,
    on = function(event, fn) callbacks[event] = fn end,
    Pad = {
        EDIT_KEY = "PADBACK", LEFT_TRIGGER = "PADLTRIGGER", RIGHT_TRIGGER = "PADRTRIGGER",
        allVariants = function(key) return {key} end,
        style = function() return "Letters" end,
        keyName = function(key) return key end,
        index = function(key) return key == "PADLTRIGGER" and 1 or 2 end,
    },
    CrossbarView = {
        root = region(), main = region(), tops = {L = region(), R = region()},
        FONT_HELP = "font", geo = {size = 40, middle = 300, mainTop = 150},
        FRAME = {fit = {scale = 1.2, x = -0.1, y = 0.075}}, MASK = "mask",
        draw = {
            art = region, texture = function(index) return index end,
            actionName = function(index) return actions[index] end,
        },
        refreshSlots = noop,
    },
    Crossbar = {
        enabled = true, SLOTS = 8, SETS = 8, header = header,
        onChange = function(fn) callbacks.refresh = fn end,
        state = function() return {mode = mode} end,
        hasAction = function(id) return actions[id] ~= nil end,
        actionInfo = function(id)
            if actions[id] then return "spell", actions[id] end
        end,
        pickup = function(id)
            assert(not combat and not cursor, "Invalid action pickup")
            cursor, actions[id] = actions[id], nil
            return true
        end,
        place = function(id)
            assert(not combat and cursor, "Invalid action placement")
            cursor, actions[id] = actions[id], cursor
            return true
        end,
    },
    Binds = {
        onCommit = function(fn) callbacks.bindings = fn end,
        claim = function(name, keys) claims[name] = keys end,
        setClaim = function(name, keys) claims[name] = keys end,
        release = function(...) for _, name in ipairs({...}) do claims[name] = nil end end,
    },
}

-- Exercise the optional handoff from WoW's assignment window via its real hooks.
GamepadActionBarEditFrame = region()
local native = GamepadActionBarEditFrame
native.EnterBindingMode, native.ExitBindingMode = noop, noop
function hooksecurefunc(frame, method, callback)
    assert(frame == native and type(frame[method]) == "function")
    callbacks[method] = callback
end
assert(loadfile("AstraPad/CrossbarEdit.lua"))("AstraPad", app)
callbacks.load()
local editor = app.CrossbarEdit
local function press(key)
    local button = assert(_G["AstraPadEdit" .. key], "Missing editor button " .. key)
    button.scripts.OnClick()
end

-- Use synthetic actions to isolate editor routing from the combat slot map.
for set = 1, 8 do
    header:SetAttribute("xiv-set", set)
    for _, side in ipairs({"L", "R"}) do
        for i = 1, 8 do
            local slot = (set - 1) * 16 + (side == "L" and 0 or 8) + i
            header:SetAttribute("xiv-slot-" .. set .. side .. "-" .. i, slot)
            assert(editor.actionFor(side, i) == slot)
        end
    end
end
local defaults = {WXL = 16, WXR = 24, LR = 128, RL = 136}
local function route(offsets)
    for name, offset in pairs(offsets) do
        for i = 1, 8 do
            header:SetAttribute("xiv-ex-" .. name .. "-" .. i, offset + i)
            assert(editor.actionFor(name, i) == offset + i)
        end
    end
end
route(defaults)
header:SetAttribute("xiv-ex-WXL-cycle", 1)
header:SetAttribute("xiv-ex-WXL-side", "R")
assert(editor.actionFor("WXL", 2) == 10, "Relative route must wrap set 8 to 1")
header:SetAttribute("xiv-ex-WXL-cycle", nil)
header:SetAttribute("xiv-set", 1)
print("PASS: editor routes all 8 sets, double taps, expanded holds and relative wrap")

-- Exercise real button callbacks for every index, first on 3R/5L/7R/8L,
-- then with X1/X2 assigned to double taps and set 2 to expanded holds.
press("Key")
for _, offsets in ipairs({
    {WXL = 40, WXR = 64, LR = 104, RL = 112},
    {WXL = 128, WXR = 136, LR = 24, RL = 16},
}) do
    route(offsets)
    for _, pair in ipairs({{"WXL", "RL"}, {"WXR", "LR"}}) do
        for i = 1, 8 do
            local source, target = offsets[pair[1]] + i, offsets[pair[2]] + i
            actions[source], actions[target] = "shield", "bolt"
            mode = pair[1]
            press(i)
            assert(editor.source == source, "Wrong combo source")
            mode = pair[2]
            press(i)
            assert(actions[target] == "shield" and actions[source] == "bolt", "Wrong combo swap")
            assert(not cursor and not editor.source and not editor.dialog)
            actions[source], actions[target] = nil, nil
        end
    end
end
-- Two routes can refer to a single physical slot. Choosing it twice must
-- ask before removing anything, even when the combo itself has changed.
route({WXL = 128, LR = 128})
actions[131] = "heal"
mode = "WXL"
press(3)
mode = "LR"
press(3)
assert(editor.dialog and editor.dialog.action == 131 and editor.dialog.choice == 2)
mode = "none"
press("Cancel")
assert(actions[131] == "heal" and not cursor)
press("Key")
actions[131], mode = nil, "L"
route(defaults)
print("PASS: remapped editor swaps, shared destination confirmation and default restoration")

actions[1], actions[2] = "heal", "bolt"
callbacks.refresh()
assert(editor.prompt:IsShown() and not editor.active)
press(1)
assert(not cursor and not editor.source, "Editing started without a request")
settings.xhbLock = true
press("Key")
assert(not editor.active, "Locked bar entered edit mode")
settings.xhbLock = false
press("Key")
assert(editor.active and header["xiv-editing"] == 1 and editor.window:IsShown())
assert(claims["xhb-edit"].PADBACK == "AstraPadEditKey")
cursor = "other item"
press(1)
assert(cursor == "other item" and not editor.source, "Unrelated cursor was changed")
ClearCursor()
press(1)
assert(editor.source == 1 and actions[1] == "heal")
press(2)
assert(not editor.source and actions[2] == "heal" and actions[1] == "bolt" and not cursor)
press(2)
mode = "WXL"
press(1)
assert(not actions[2] and actions[17] == "heal" and not cursor, "Move to double-tap slot")
press(1)
press(1)
assert(editor.dialog.choice == 2 and actions[17] == "heal", "Delete defaults to No")
mode = "none"
callbacks.refresh()
press("Confirm")
assert(not editor.dialog and actions[17] == "heal")
mode = "WXL"
press(1)
mode = "none"
press("Left")
press("Confirm")
assert(not editor.dialog and not actions[17] and not cursor)
press("Key")
assert(not editor.active and not editor.window:IsShown())
assert(not claims["xhb-edit"] and not claims["xhb-edit-triggers"])
print("PASS: bar lock, occupied cursor, move, swap, remove confirmation and exit")

local pickups = 0
local function pickup(spell)
    cursor = spell
    pickups = pickups + 1
end
mode = "L"
assert(editor.placeFrom(pickup, {"shield"}))
press(1)
assert(editor.dialog.replace and editor.dialog.choice == 2 and pickups == 0)
mode = "none"
press("Cancel")
assert(actions[1] == "bolt" and editor.active and not editor.dialog)
mode = "L"
press(1)
mode = "none"
press("Left")
press("Confirm")
assert(actions[1] == "shield" and not cursor and pickups == 1 and not editor.active)
print("PASS: replacing an occupied slot needs explicit confirmation")

native:SetAlpha(0.7)
native.activeMode = "BROWSE"
native.BindingInfoFrame = {
    ActionIcon = {GetTexture = function() return "texture" end},
    ActionName = {GetText = function() return "heal" end},
}
native.pickupFunc, native.pickupParams = pickup, {"heal"}
GAMEPAD_FACE_RIGHT = "PAD2"
function GetBindingAction() return "CLICK NativeBack:LeftButton" end
callbacks.EnterBindingMode(native)
assert(not editor.active and native.alpha == 0.7, "Unexpected takeover while browsing")
native.activeMode = "BIND_ACTION"
settings.xhbPlaceEdit = false
callbacks.EnterBindingMode(native)
assert(not editor.active and native.alpha == 0.7)
settings.xhbPlaceEdit = true
callbacks.EnterBindingMode(native)
assert(editor.active and native.alpha == 0 and claims["xhb-edit-triggers"].PADLTRIGGER == "NativeBack")
callbacks.ExitBindingMode()
assert(not editor.active and native.alpha == 0.7 and pickups == 1, "Cancel restores native window")
C_GamePad = {GetDeviceMappedState = function() return {buttons = {true, false}} end}
callbacks.EnterBindingMode(native)
callbacks.ExitBindingMode()
assert(editor.active and native.alpha == 0.7 and pickups == 1)
mode = "LR"
press(8)
assert(actions[136] == "heal" and pickups == 2 and not editor.active)
print("PASS: native browsing, opt-out, cancellation, trigger handoff and explicit placement")

press("Key")
press(8)
assert(editor.source == 136)
combat = true
callbacks.PLAYER_REGEN_DISABLED()
assert(not editor.active and not editor.source and not editor.prompt:IsShown())
press(8)
press("Key")
assert(not editor.active and actions[136] == "heal", "Editor must not alter slots in combat")
combat = false
callbacks.PLAYER_REGEN_ENABLED()
assert(not header["xiv-editing"] and not editor.pendingStop)
assert(not claims["xhb-edit"] and not claims["xhb-edit-triggers"])
print("PASS: entry into combat closes the editor and defers protected cleanup")

-- A keyboard bar, addon or mouse can change the underlying storage while
-- a source is selected or Yes is pending. No slot event is guaranteed.
do
    local bar = app.Crossbar
    mode, actions[1], actions[2] = "L", "heal", "bolt"
    press("Key")
    press(1)
    actions[1] = "buff"
    warning = nil
    press(2)
    assert(warning and not editor.source and not cursor)
    assert(actions[1]=="buff" and actions[2]=="bolt", "Stale source moved")
    press(1)
    press(1)
    mode = "none"
    press("Left")
    actions[1] = "new"
    press("Confirm")
    assert(actions[1]=="new" and not cursor and not editor.source and not editor.dialog, "Removed a replacement")
    mode = "L"
    press(1)
    press(1)
    callbacks.ACTIONBAR_SLOT_CHANGED()
    assert(editor.dialog, "Unrelated slot event interrupted confirmation")
    actions[1] = "third"
    callbacks.ACTIONBAR_SLOT_CHANGED()
    assert(not editor.dialog and not editor.source and not cursor, "Stale question stayed open")
    actions[1] = "new"
    mode = "L"
    press(1)
    press(1)
    mode = "none"
    press("Left")
    cursor = "mouse spell"
    editor.mouse({action=1}, false)
    assert(cursor=="mouse spell" and not editor.dialog and not editor.source)
    ClearCursor()
    press("Confirm")
    assert(actions[1]=="new", "A competing mouse edit left the old Yes armed")
    local prior = pickups
    assert(editor.placeFrom(pickup, {"shield"}))
    mode = "L"
    press(1)
    mode = "none"
    press("Left")
    actions[1] = "different"
    press("Confirm")
    assert(actions[1]=="different" and not cursor and not editor.dialog and pickups==prior)
    press("Key")
    print("PASS: stale move, removal, mouse drop and replacement never pick up the changed action")

    -- Simulate a competing edit during pickup and a rejected destination.
    mode = "L"
    local place, take = bar.place, bar.pickup
    for _, failure in ipairs({"raced","rejected","noop"}) do
        actions[1], actions[2], warning = "heal", "bolt", nil
        function bar.pickup(id)
            local ok = take(id)
            if failure == "raced" then actions[2] = "replacement" end
            return ok
        end
        function bar.place(id)
            if id == 2 then
                assert(failure ~= "raced", "Overwrote changed destination")
                return failure == "noop"
            end
            return place(id)
        end
        press("Key")
        press(1)
        press(2)
        assert(warning and not cursor and actions[1]=="heal" and not editor.source)
        assert(actions[2]==(failure=="raced" and "replacement" or "bolt"))
        press("Key")
    end
    bar.pickup = take
    for _, result in ipairs({true,false}) do
        function bar.place() return result end
        warning = nil
        actions[1] = nil
        assert(editor.placeFrom(pickup, {"shield"}))
        press(1)
        assert(warning and editor.active and not actions[1] and cursor=="shield", "Lost failed placement")
        ClearCursor()
        press("Key")
    end
    bar.place = place
    print("PASS: racing, rejected and silently ignored placements preserve the source or cursor and warn")
end
