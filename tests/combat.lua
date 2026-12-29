-- Run from the workspace with Lua 5.1: lua tests/combat.lua
-- Exercise the shipped secure wrappers and attributes. Frame priorities,
-- combat restrictions and casting itself still need checking in WoW.
local function noop() end
local function equal(actual, expected, label)
    assert(actual == expected, label .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
end

local function snippet(source, name)
    local args = "self, owner, down, message, newstate, ..."
    return assert(loadstring("return function(" .. args .. ")\n" .. source .. "\nend", name))()
end

local frames, serial = {}, 0
local combat, secureDepth = false,0
local function securely(fn, ...)
    secureDepth=secureDepth+1
    local a,b=fn(...)
    secureDepth=secureDepth-1
    return a,b
end
local function protectedWrite(frame)
    assert(not frame.wheelProtected or not combat or secureDepth>0, "insecure wheel write during lockdown")
end
local Frame = {
    RegisterEvent = noop, SetPoint = noop,
    SetSize = noop, Hide = noop, Show = noop,
}
Frame.__index = Frame
function CreateFrame(kind, name)
    local frame = setmetatable({name = name, attr = {}, bindings = {}, refs = {}, wraps = {}}, Frame)
    frames[#frames + 1] = frame
    if name then
        assert(not _G[name], "Duplicate frame " .. name)
        _G[name] = frame
    end
    return frame
end
function Frame:GetName() return self.name end
function Frame:RegisterForClicks(...)
    for _, edge in ipairs({...}) do
        if edge == "AnyUp" then self.clickOnRelease = true end
    end
end
function Frame:SetScript(event, fn) self[event] = fn end
function Frame:HookScript(event, fn)
    if event == "OnAttributeChanged" then self.changed = fn end
    if event == "OnClick" then self.clickHook = fn end
end
function Frame:SetAttribute(key, value)
    protectedWrite(self)
    local old = self.attr[key]
    self.attr[key] = value
    if old ~= value and self.changed then
        local depth=secureDepth
        secureDepth=0
        self.changed(self,key,value)
        secureDepth=depth
    end
end
function Frame:SetShown(visible) self.shown = visible end
function Frame:Show() protectedWrite(self); self.shown=true end
function Frame:Hide() protectedWrite(self); self.shown=false end
function Frame:IsShown() return self.shown end
Frame.IsVisible = Frame.IsShown
function Frame:GetAttribute(key) return self.attr[key] end
function Frame:SetFrameRef(key, value) self.refs[key] = value end
function Frame:GetFrameRef(key) return self.refs[key] end
function Frame:RunAttribute(key, ...)
    -- WoW strips frame handles from nested RunAttribute arguments. Preserve
    -- nil positions so later scalars still reach the correct parameters.
    local args, n = {...}, select("#", ...)
    for i=1,n do
        if getmetatable(args[i]) == Frame then args[i] = nil end
    end
    return securely(snippet(assert(self.attr[key], key), key), self, nil, nil, nil, nil, unpack(args, 1, n))
end
function Frame:SetBindingClick(_, key, name)
    serial = serial + 1
    self.bindings[key] = {name = name, serial = serial}
end
function Frame:ClearBindings() self.bindings = {} end
function Frame:ClearBinding(key) self.bindings[key] = nil end
Frame.SetBinding = Frame.SetBindingClick
ClearOverrideBindings = Frame.ClearBindings
SetOverrideBindingClick = Frame.SetBindingClick
SetOverrideBinding = Frame.SetBinding
local function binding(key)
    local newest
    for _, frame in ipairs(frames) do
        local entry = frame.bindings[key]
        if entry and (not newest or newest.serial < entry.serial) then newest = entry end
    end
    return newest and newest.name
end

function SecureHandlerExecute(frame, body) return snippet(body, "execute")(frame) end
function SecureHandlerWrapScript(frame, event, owner, before, after)
    if event == "OnClick" then
        table.insert(frame.wraps, 1, {
            owner = owner, before = snippet(before, frame.name),
            after = after and snippet(after, frame.name .. "-post"),
        })
    end
end
local drivers = {}
local function state(frame, key, value)
    frame:SetAttribute("state-" .. key, value)
    local source = frame:GetAttribute("_onstate-" .. key)
    if source then securely(snippet(source,key),frame,nil,nil,nil,value) end
end
-- Evaluate only the conditions emitted by the form driver. A manual R1 pick
-- must survive a repeat evaluation until the driver's result actually changes.
local function form(frame, bonus, index, stealth)
    frame.bonus, frame.formIndex, frame.stealth = bonus, index, stealth
    local active = {stealth = stealth or false, nostealth = not stealth}
    if bonus then active["bonusbar:" .. bonus] = true end
    if index then active["form:" .. index] = true end
    for clause in frame.formDriver:gmatch("[^;]+") do
        local matches = true
        local condition = clause:match("%[([^%]]+)%]")
        if condition then
            for key in condition:gmatch("[^,]+") do
                if not active[key] then matches = false end
            end
        end
        if matches then
            local value = assert(clause:match("(%d+)%s*$"), clause)
            if frame:GetAttribute("state-xivform") ~= value then state(frame, "xivform", value) end
            return
        end
    end
    error("No default in form driver " .. frame.formDriver)
end
function RegisterStateDriver(frame, key, driver)
    if key == "astraroster" then
        state(frame, key, driver:find("sample", 1, true) and "sample" or "two")
    elseif key == "xivform" then
        assert(not combat, "Form driver registered in combat")
        frame.formDriver = driver
        form(frame, frame.bonus, frame.formIndex, frame.stealth)
    else
        local fighting, idle = driver:match("^%[combat%]%s+(%w+)%s*;%s*(%w+)$")
        if fighting then
            local function change() state(frame, key, combat and fighting or idle) end
            drivers[#drivers+1] = change
            change()
        end
    end
end

local held, actions = {}, {}
local LT, RT, RB, B = "PADLTRIGGER", "PADRTRIGGER", "PADRSHOULDER", "PAD2"
local buttons = {PADLTRIGGER = 0, PADRTRIGGER = 1, PADRSHOULDER = 2, PADLSHOULDER = 3}
local units = {player = true, party1 = true, party2 = true, pet = true, target = true}
local guid = {}
local native = 181
C_GamePad = {
    ButtonBindingToIndex = function(k) return buttons[k] end,
    GetDeviceMappedState = function() return {buttons = held} end,
}
C_GamepadUI = {GetFirstGamepadActionStorageSlotIndex = function() return native end}
C_Spell = {GetSpellName = function() return "Shoot" end}
-- Flush next-frame work by default. Coalescing tests install a controlled
-- timer so a discarded callback cannot leave a queue armed across cases.
C_Timer = {After = function(delay, fn) if delay == 0 then fn() end end}
InputUtil = {IsGamepadUIEnabled = function() return true end}
function GetGamePadState() return {buttons = held} end
function GetBindingAction() return "" end
function GetCVar() return "NONE" end
IsAltKeyDown, IsControlKeyDown, IsShiftKeyDown = noop, noop, noop
function PlayerInCombat() return combat end
InCombatLockdown = PlayerInCombat
function IsInGroup() return units.party1 or units.raid1 or false end
function GetTime() return 100 end
function GetNumGroupMembers() return 3 end
function IsInRaid() return units.raid1 == true end
function UnitExists(u) return units[u] == true end
function UnitGUID(u) return units[u] and (guid[u] or "GUID-" .. u) end
function UnitIsUnit(a, b) return a == b end
function SecureCmdOptionParse(s)
    if s:find("@target,harm", 1, true) then return "1" end
    return "0"
end
function GetActionInfo(slot)
    if actions[slot] then return unpack(actions[slot]) end
end
local cursor
function HasAction(slot) return actions[slot] ~= nil end
function GetCursorInfo() if cursor then return unpack(cursor) end end
function ClearCursor() cursor = nil end
function PickupAction(slot) cursor, actions[slot] = actions[slot], nil end
function PlaceAction(slot) cursor, actions[slot] = actions[slot], cursor end
function IsSpellHarmful(id) return id == 10 end
function IsSpellHelpful(id) return id == 20 end
function IsHelpfulItem(id) return id == 30 end
function newtable(...) return {...} end
hooksecurefunc = noop
local gameBar = {
    dpadLeftButton = CreateFrame("Button", "GameLeft"),
    dpadTopButton = CreateFrame("Button", "GameQuests"),
    faceRightButton = CreateFrame("Button", "GameBags"),
    faceLeftButton = CreateFrame("Button", "GameSheathe"),
}
function gameBar:GetActionButtonByIndex(i)
    if not self[i] then self[i] = CreateFrame("Button", "GameSlot" .. i) end
    return self[i]
end
function GetBindingKey() return nil end
GamepadMainActionBarFrame = {PageUnit = {actionBars = {shortcutsBar = gameBar}}}

local app = {active = true, CrossbarView = {refreshSlots = noop, refresh = noop}, PartyList = {
    UNITS = {"player", "party1", "party2", "party3", "party4"},
    shows = function() return true end, layout = noop, restyle = noop,
}, Theme = {refresh = noop, checkLook = noop}, OptionsView = {draw = noop, hide = noop}}
function app.PartyList.preview(visible) app.PartyList.testing = visible end
for _, file in ipairs({"Core","Log","Layout","Party","Actions","Controls","Pad","Binds","Keybinds",
                       "Crossbar","PartyNav","CrossbarEdit","Options"}) do
    assert(loadfile("AstraPad/" .. file .. ".lua"))("AstraPad", app)
end
UIParent = {GetWidth = function() return 1920 end, GetHeight = function() return 1080 end}
app.Layout.add("xhb", {
    GetWidth = function() return 600 end, GetHeight = function() return 200 end,
    SetScale = noop, SetPoint = noop, ClearAllPoints = noop,
})
app.Party.own = {}
for i, unit in ipairs(app.PartyList.UNITS) do
    local marks = {}
    for _, kind in ipairs(app.Party.KINDS) do marks[kind] = CreateFrame("Frame") end
    app.Party.own[i] = {unit = unit, frame = unit}
    app.Party.marks[unit] = marks
end
local bar, nav = app.Crossbar, app.PartyNav
assert(bar.enable())
nav.refresh()
local header = bar.header
local function fire(event)
    for _, fn in ipairs(app.handlers[event]) do fn(event) end
end
local function setCombat(inFight)
    combat = inFight
    for _, driver in ipairs(drivers) do driver() end
    fire(combat and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
end

-- Simulate key transitions with the actual scripts installed by the addon.
-- A wrapper's second result supplies the optional post-action message.
local function click(key, down, nativeButton)
    if buttons[key] then held[buttons[key] + 1] = down end
    local name = assert(binding(key) or nativeButton, "No binding for " .. key)
    local button = assert(_G[name], "No button called " .. name)
    local after = {}
    for _, wrapper in ipairs(button.wraps) do
        local result, message = securely(wrapper.before,button,wrapper.owner,down)
        if result == false then return nil, false end
        if message and wrapper.after then after[#after+1] = {wrapper, message} end
    end
    if button.OnClick and (down or button.clickOnRelease) then button:OnClick("LeftButton", down) end
    if button.clickHook then button:clickHook("LeftButton", down) end
    local unit = button:GetAttribute("unit")
    for i = #after, 1, -1 do
        local wrapper, message = unpack(after[i])
        securely(wrapper.after,button,wrapper.owner,down,message)
    end
    return unit, true
end
local function trigger(key, down, expected)
    click(key, down)
    equal(bar.state().mode, expected, key .. (down and " press" or " release"))
end
local function action(key, kind, id, expected)
    local name = assert(binding(key), key)
    assert(name:match("^AstraPadPress%d+$"), key .. " routed to " .. name)
    local button = _G[name]
    local slot = assert(button:GetAttribute("action"))
    local function modifiers(enabled, phase)
        for _, flag in ipairs({"checkselfcast", "checkfocuscast", "checkmouseovercast"}) do
            equal(not not button:GetAttribute(flag), enabled, key .. " " .. phase .. " " .. flag)
        end
    end
    actions[slot] = {kind, id}
    local unit, executed = click(key, true)
    equal(executed, true, key .. " ordinary action reaches secure click")
    equal(button:GetAttribute("type"), "action", key .. " action type")
    equal(button:GetAttribute("action"), slot, key .. " active slot")
    equal(unit, expected, key .. " " .. kind .. " destination")
    modifiers(expected == nil, "press")
    click(key, false)
    equal(button:GetAttribute("unit"), nil, key .. " released unit")
    modifiers(true, "release")
end

local function allSlots()
    local seen = {}
    local function unique(slot)
        assert(type(slot) == "number" and slot > 0 and not seen[slot], "Missing or duplicate slot " .. tostring(slot))
        seen[slot] = true
    end
    for set = 1, 8 do
        for i = 1, 8 do
            unique(bar.slotFor(set, "L", i))
            unique(bar.slotFor(set, "R", i))
        end
    end
    for i = 1, 8 do
        unique(bar.extraSlot(1, i))
        unique(bar.extraSlot(2, i))
    end
end
allSlots()
for i, offset in ipairs({5,4,6,7,9,8,10,11}) do
    equal(bar.slotFor(1, "L", i), native + offset, "first row native order")
    equal(bar.slotFor(2, "R", i), native + offset + 36, "double-tap native order")
    equal(bar.extraSlot(1, i), native + offset + 16, "left-then-right native order")
    equal(bar.extraSlot(2, i), native + offset + 44, "right-then-left native order")
end
native = nil
bar.map = bar.layout()
allSlots()
native = 181
bar.map = bar.layout()
local function slots(set, side)
    for i, key in ipairs(app.Pad.SLOT_KEYS) do
        local expected = set == "X" and bar.extraSlot(side, i) or bar.slotFor(set, side, i)
        local button = "AstraPadPress" .. i
        equal(binding(key), button, key .. " binding")
        equal(_G[button]:GetAttribute("action"), expected, key .. " slot")
    end
end

-- Mirror the DualSense layout from the client report, including hidden
-- upper banks and the face-only double tap. Both X labels are covered.
do
    local before = actions
    actions = {}
    local options = {xhbWX8=false,xhbShowTop=false,xhbDoubleLayout="cross",xhbTapTicks=2}
    for name,value in pairs(options) do app.store(name,value) end
    assert(bar.refresh())
    for _, inFight in ipairs({false,true}) do
        setCombat(inFight)
        for _, key in ipairs({LT,RT}) do
            local side = key == LT and "L" or "R"
            for set=1,2 do
                if set == 2 then
                    trigger(key,true,side)
                    trigger(key,false,"none")
                end
                trigger(key,true,set == 1 and side or "WX"..side)
                for i=5,8 do
                    local face = app.Pad.SLOT_KEYS[i]
                    equal(binding(face),"AstraPadPress"..i,"face button on "..side)
                    equal(_G[binding(face)]:GetAttribute("action"),bar.slotFor(set,side,i),"expected face slot")
                    action(face,"spell",10,nil)
                end
                trigger(key,false,"none")
            end
        end
    end
    setCombat(false)
    actions = before
    for name in pairs(options) do app.store(name,nil) end
    assert(bar.refresh())
    print("PASS: all four face buttons reach direct spells on L2, R2 and both hidden double taps in and out of combat")
end

-- A targeting press or extra action consumes the trigger even if the
-- player releases both buttons before the very first timer tick.
do
    ExtraActionButton1 = CreateFrame("Button", "ExtraActionButton1")
    for _, ticks in ipairs({2,5}) do
        app.store("xhbTapTicks", ticks)
        assert(bar.refresh())
        setCombat(true)
        for _, key in ipairs({LT, RT}) do
            local side = key == LT and "L" or "R"
            for _, chord in ipairs({RB, "PADLSHOULDER", "PADRSTICK"}) do
                trigger(key,true,side)
                local button = _G[assert(binding(chord))]
                trigger(chord,true,side)
                if chord == "PADRSTICK" then
                    equal(button:GetAttribute("clickbutton"), ExtraActionButton1, "extra action target")
                else
                    equal(button:GetAttribute("type"), "macro", "target macro")
                    assert(button:GetAttribute("macrotext"):find("/targetenemy",1,true))
                end
                trigger(chord,false,side)
                trigger(key,false,"none")
                equal(header:GetAttribute("xiv-armed-"..side), nil, "used trigger never arms")
                trigger(key,true,side)
                slots(1,side)
                trigger(key,false,"none")
                trigger(key,true,"WX"..side)
                slots(2,side)
                trigger(key,false,"none")
            end
        end
        setCombat(false)
    end
    app.store("xhbTapTicks",nil)
    ExtraActionButton1 = nil
    assert(bar.refresh())
    print("PASS: quick enemy cycles and extra action consume both triggers, deliberate empty taps still work")
end

do
    local original = actions
    actions = {}
    setCombat(true)
    click("PADDDOWN", true)
    click("PADDDOWN", true)
    equal(nav.pick(), "party1", "trigger roll ally")
    local function press(expectedSlot, expectedMode, expectedUnit)
        local unit, executed = click("PAD3",true)
        assert(executed)
        equal(header:GetAttribute("xiv-mode"), expectedMode, "roll mode")
        equal(AstraPadPress6:GetAttribute("action"), expectedSlot, "roll action")
        equal(unit, expectedUnit, "first press after physical transition")
        for _, attr in ipairs({"checkselfcast","checkfocuscast","checkmouseovercast"}) do
            equal(AstraPadPress6:GetAttribute(attr), expectedUnit == nil, "roll "..attr)
        end
        click("PAD3",false)
        equal(AstraPadPress6:GetAttribute("unit"), nil, "unit cleared on up")
    end
    for _, pair in ipairs({{LT,RT,"L","LR",1},{RT,LT,"R","RL",2}}) do
        local first,second,side,mode,extra = unpack(pair)
        local single,both = bar.slotFor(1,side,6), bar.extraSlot(extra,6)
        actions[single],actions[both] = {"spell",10},{"spell",20}
        trigger(first,true,side)
        held[buttons[second]+1] = true
        press(both,mode,"party1")
        press(both,mode,"party1")
        held[buttons[second]+1] = false
        press(single,side,nil)
        actions[single],actions[both] = {"item",30},{"macro",20}
        held[buttons[second]+1] = true
        press(both,mode,nil)
        held[buttons[second]+1] = false
        press(single,side,"party1")
        trigger(first,false,"none")
    end
    click(B,true)
    setCombat(false)
    actions = original
    print("PASS: both trigger orders route the first direct heal, attack, macro and helpful item to the current slot")
end

do
    local original = actions
    actions = {}
    app.store("navConfirm",true)
    nav.refresh()
    setCombat(true)
    local function ally()
        click("PADDDOWN",true)
        click("PADDDOWN",true)
        equal(nav.pick(),"party1","select first ally")
        equal(binding("PAD1"),"AstraPadNavConfirm","can confirm live selection")
    end
    local function expectBlocked(kind,id)
        local slot = AstraPadPress6:GetAttribute("action")
        actions[slot] = {kind,id}
        local unit, fired = click("PAD3",true)
        equal(fired,false,"suppress stale helpful action")
        equal(unit,nil,"no fallback target")
        equal(nav.pick(),nil,"clear obsolete pick")
        click("PAD3",false)
    end
    ally()
    trigger(LT,true,"L")
    units.party1 = nil
    expectBlocked("spell",20)
    trigger(LT,false,"none")
    equal(binding("PAD1"),nil,"departed ally cannot be confirmed")
    units.party1 = true
    ally()
    -- Execute the actual child snippets used by the secure group header.
    -- The ordinary GROUP_ROSTER_UPDATE callback cannot change bindings.
    local child = CreateFrame("Frame")
    local watch = nav.rosterWatch
    function child:GetParent() return watch end
    function watch:GetParent() return nav.header end
    child.SetWidth, child.SetHeight = noop, noop
    snippet(watch:GetAttribute("initialConfigFunction"),"init roster child")(child)
    local refresh = snippet(child:GetAttribute("refreshUnitChange"),"roster update")
    guid.party1 = "replacement"
    fire("GROUP_ROSTER_UPDATE")
    refresh(child)
    equal(nav.pick(),nil,"replacement cannot inherit selection")
    equal(binding("PAD1"),nil,"replacement cannot inherit confirm")
    equal(binding(B),nil,"no hidden party binding")
    held[buttons.PADLSHOULDER+1] = true
    local _, confirmed = click("PADDRIGHT",true)
    equal(confirmed,false,"LB+right cannot target replacement")
    held[buttons.PADLSHOULDER+1] = false
    trigger(RT,true,"R")
    action("PAD3","spell",10,nil)
    action("PAD3","macro",20,nil)
    expectBlocked("item",30)
    trigger(RT,false,"none")
    ally()
    trigger(LT,true,"L")
    action("PAD3","spell",20,"party1")
    trigger(LT,false,"none")
    setCombat(false)
    equal(nav.pick(),"party1","deliberate reselection survives combat end")
    click(B,true)
    guid.party1 = nil
    app.store("navConfirm",nil)
    nav.refresh()
    actions = original
    print("PASS: departure and secure same-size roster refresh block stale heals and confirmation, fresh selections work")
end

do
    app.PartyList.order = {3,2,1,4,5}
    nav.syncOrder()
    setCombat(true)
    click("PADDDOWN", true)
    equal(nav.pick(),"party2","first sorted tank")
    trigger(LT,true,"L")
    action(B,"spell",20,"party2")
    action(B,"spell",10,nil)
    trigger(LT,false,"none")
    click("PADDDOWN", true)
    equal(nav.pick(),"party1","second sorted healer")
    click("PADDDOWN", true)
    equal(nav.pick(),"player","third sorted self")
    trigger(RT,true,"R")
    action(B,"spell",20,"player")
    trigger(RT,false,"none")
    click("PADDDOWN",true)
    equal(nav.pick(),"party2","wrap skipped empty slots")
    units.party2 = nil
    state(nav.header, "astraroster", "one")
    click("PADDUP",true)
    equal(nav.pick(),"party1","skip departed tank at start of still-frozen order")
    units.party2 = true
    state(nav.header, "astraroster", "two")
    setCombat(false)
    app.PartyList.order = nil
    nav.syncOrder()
    for i=1,5 do state(header,"xivtick","idle") end
    print("PASS: sorted secure traversal, heals on tank and self, hostile targeting and mid-combat departures")
end

-- Load the real input path with a minimal renderer. All protected writes
-- during combat must come from the wrapped physical clicks/state snippets.
local stick = {x=0,y=0}
local axisMode = "0"
C_CVar = {
    GetCVar = function(name) return name == "GamePadStickAxisButtons" and axisMode or GetCVar(name) end,
    SetTempCVar = function(name,v) assert(not combat and name=="GamePadStickAxisButtons"); axisMode=v end,
    RemoveTempCVar = function(name) assert(not combat and name=="GamePadStickAxisButtons"); axisMode="0" end,
}
function GetGamePadState() return {buttons=held,sticks={{},stick}} end
function GetFlyoutInfo(id)
    assert(not combat)
    if id == 10 then return "Summon Demon","",6,true end
    if id == 11 then return "Aspects","",3,true end
end
function GetFlyoutSlotInfo(id,index)
    if id==11 then return unpack(({ {5118,5118,true,"Aspect of the Cheetah",0}, {13165,13165,true,"Aspect of the Hawk",0}, {13163,13163,false,"Aspect of the Monkey",0} })[index]) end
    local spells = {{688,688,true,"Imp",0},{689,689,true,"Imp",0},{690,690,false,"Succubus",0},
                    {697,701,true,"Voidwalker",0},{702,702,true,"Off spec",5},{703,703,true,"Pet",0}}
    return unpack(spells[index])
end
function GetCallPetSpellInfo(id) if id==703 then return 1,"" end end
C_Spell.GetSpellTexture = function(id) return id+100 end
assert(loadfile("AstraPad/SpellWheel.lua"))("AstraPad",app)
local wheel = app.SpellWheel
-- The renderer has its own suite; this test provides cached protected
-- visual handles, including all eight secure selection overlays.
local prepared = {}
wheel.prepareCombat = function(h,list)
    local f = prepared[list.id]
    if not f then
        f = CreateFrame("Frame")
        f.wheelProtected=true
        for i=1,8 do
            local marker=CreateFrame("Frame")
            marker.wheelProtected=true
            f:SetFrameRef("choice-"..i,marker)
        end
        prepared[list.id]=f
    end
    f:Hide()
    h:SetFrameRef("ap-combat-"..list.id,f)
    h:SetAttribute("ap-combat-ready-"..list.id,true)
end
wheel.openVisual = function(list,index,mode)
    wheel.owner,wheel.list,wheel.index,wheel.mode = list.id,list,index,mode
    return true
end
wheel.highlight = function(index) wheel.selected=index end
local groupSlot = bar.slotFor(1,"L",7)
actions[groupSlot] = {"flyout",10}
wheel.prepare()
header:GetFrameRef("ap-display").wheelProtected=true
assert(wheel.ready and not wheel.axes and axisMode=="0",bar.lastError)
assert(header:GetAttribute("ap-ready-10"),bar.lastError)
do
    local old, timer, reads, pending = GetActionInfo, C_Timer.After, 0
    function GetActionInfo(slot) reads=reads+1; return old(slot) end
    C_Timer.After = function(delay,f)
        assert(delay==0 and not pending, "slot and spell events share one queue")
        pending=f
    end
    local function flush()
        local f=assert(pending)
        pending=nil
        f()
    end
    for _, events in ipairs({
        {"ACTIONBAR_SLOT_CHANGED","SPELLS_CHANGED","SPELL_FLYOUT_UPDATE"},
        {"SPELLS_CHANGED","SPELL_FLYOUT_UPDATE","ACTIONBAR_SLOT_CHANGED"},
        {"SPELLS_CHANGED","PET_STABLE_UPDATE","SPELL_FLYOUT_UPDATE"},
    }) do
        reads=0
        for _, event in ipairs(events) do fire(event) end
        equal(reads,0,"defer spell snapshot")
        flush()
        equal(reads,144,"one spell snapshot")
    end
    reads=0
    fire("SPELLS_CHANGED")
    setCombat(true)
    flush()
    fire("PET_STABLE_UPDATE")
    equal(reads,0,"no spell snapshot during lockdown")
    setCombat(false)
    equal(reads,144,"one deferred spell snapshot on combat exit")
    reads=0
    local mapped, config = C_GamePad.GetDeviceMappedState, C_GamePad.StickIndexToConfigName
    C_GamePad.GetDeviceMappedState=function() return {buttons=held,stickCount=2} end
    C_GamePad.StickIndexToConfigName=function(i) return i==0 and "Camera" or "Movement" end
    setCombat(true)
    fire("GAME_PAD_CONFIGS_CHANGED")
    equal(header:GetAttribute("ap-stick"),2,"defer camera remap in combat")
    setCombat(false)
    equal(header:GetAttribute("ap-stick"),1,"camera remapped on regen")
    C_GamePad.GetDeviceMappedState, C_GamePad.StickIndexToConfigName = mapped, config
    fire("GAME_PAD_CONNECTED")
    equal(header:GetAttribute("ap-stick"),2,"camera reset on reconnect")
    assert(not pending and reads==0,"device changes never scan the action bars")
    GetActionInfo,C_Timer.After = old,timer
    print("PASS: slot, flyout and spell bursts in either order share a single 144-slot scan, including combat deferral")
end
do
    local timer,apply = C_Timer.After,C_GamePad.ApplyConfigs
    local pending,changes = nil,0
    C_Timer.After = function(delay,fn)
        assert(delay==0 and not pending)
        pending = fn
    end
    C_GamePad.ApplyConfigs = function() assert(not combat); changes = changes+1 end
    local function flush()
        local fn = assert(pending)
        pending = nil
        fn()
    end
    local function open()
        header:RunAttribute("ap-open",10,groupSlot,7,"L")
    end
    local function close()
        header:RunAttribute("ap-close")
        header:RunAttribute("xiv-apply")
    end
    open()
    equal(axisMode,"0","no global controller changes from protected click")
    close()
    flush()
    equal(changes,0,"cancel before the next frame leaves settings alone")
    open()
    flush()
    assert(wheel.axes and axisMode=="1")
    wheel.prepare()
    equal(changes,1,"refresh while open does not reapply gamepad settings")
    close()
    flush()
    equal(axisMode,"0","release digital buttons with spell group still assigned")
    equal(changes,2,"restore original controller setting once")
    app.ClassWheels={current=function() return true end}
    open()
    flush()
    equal(axisMode,"0","native flyout retains analog input")
    equal(header:GetAttribute("ap-wheel"),nil,"native wheel prevents opening")
    app.ClassWheels=nil
    open()
    flush()
    app.ClassWheels={current=function() return true end}
    wheel.yieldToNative()
    flush()
    equal(wheel.owner,nil,"custom wheel dismissed for native flyout")
    equal(axisMode,"0","release axis mode immediately for native flyout")
    app.ClassWheels=nil
    open()
    flush()
    setCombat(true)
    equal(header:GetAttribute("ap-wheel"),nil,"secure combat driver disarms active wheel")
    flush()
    equal(axisMode,"1","no writes during lockdown")
    setCombat(false)
    equal(axisMode,"0","restore after combat")
    combat=true
    open()
    assert(not wheel.axes and axisMode=="0","no temporary axis change for combat wheel")
    equal(header:GetAttribute("ap-wheel"),10,"cached combat wheel opens")
    assert(prepared[10]:IsShown())
    equal(binding("PADRSTICKUP"),nil,"combat uses analog selection and explicit confirm")
    close()
    flush()
    assert(not prepared[10]:IsShown())
    combat=false
    axisMode="1"
    open()
    flush()
    close()
    flush()
    equal(axisMode,"1","preserve player's existing digital mode")
    equal(changes,6,"existing player setting left alone")
    C_Timer.After,C_GamePad.ApplyConfigs=timer,apply
    print("PASS: virtual stick directions only during active spell wheel, native priority and deferred cleanup")
end

setCombat(true)
equal(binding("PADFORWARD"), nil, "Start stays with WoW")
equal(binding("PADBACK"), nil, "Back outside the hotbar")
click("PADDDOWN", true)
equal(nav.pick(), "player", "first party row")
click("PADDUP", true)
equal(nav.pick(), "party2", "wrap and skip pets")
click("PADDUP", true)
equal(nav.pick(), "party1", "select ally")
equal(app.Party.marks.party1.soft.shown, true, "highlight on ally")
equal(app.Party.marks.player.soft.shown, false, "previous highlight cleared")
equal(binding("PAD1"), nil, "A does not promote ally")
equal(binding(B), "AstraPadNavCancel", "bare B cancels")
click("PADDRIGHT", true)
assert(AstraPadNavRight:GetAttribute("macrotext"):find("/targetenemy", 1, true))
equal(nav.pick(), "party1", "cycling enemies keeps selection")
trigger(LT, true, "L")
slots(1, "L")
do
    local up,right = "PADRSTICKUP","PADRSTICKRIGHT"
    local _,used = click(B,true)
    equal(used,false,"combat suppresses ordinary flyout action")
    equal(header:GetAttribute("ap-wheel"),10,"combat opens cached group")
    equal(wheel.owner,10,"combat UI state")
    assert(wheel.combat and prepared[10]:IsShown())
    equal(binding("PADRSTICKUP"),nil,"no digital stick overrides in combat")
    click(B,false)
    stick.y=1
    state(header,"xivtick","idle")
    equal(wheel.selected,1,"combat analog selection")
    assert(prepared[10]:GetFrameRef("choice-1"):IsShown())
    stick.y=0
    state(header,"xivtick","idle")
    assert(prepared[10]:IsShown(),"centering does not cast")
    click("PADDRIGHT",true)
    equal(wheel.selected,3,"combat D-pad cycles learned spells")
    assert(not prepared[10]:GetFrameRef("choice-1"):IsShown())
    assert(prepared[10]:GetFrameRef("choice-3"):IsShown())
    local _,continued=click("PAD1",true)
    equal(continued,true,"physical confirm casts cached spell")
    equal(AstraPadWheelKey1:GetAttribute("spell"),697,"combat spell ID")
    assert(not prepared[10]:IsShown() and not wheel.owner)
    slots(1,"L")
    click(B,true)
    click(B,true)
    assert(not prepared[10]:IsShown() and not wheel.owner)
    slots(1,"L")
    click(B,true)
    actions[groupSlot]={"flyout",99}
    click("PAD1",true)
    assert(not prepared[10]:IsShown() and not wheel.owner)
    actions[groupSlot]={"flyout",10}
    slots(1,"L")
    click(B,true)
    setCombat(false)
    assert(not prepared[10]:IsShown() and not wheel.owner)
    slots(1,"L")
    print("PASS: prepared combat flyouts select, confirm, cancel, reject stale source and close on combat exit")
    actions[groupSlot]={"flyout",11}
    local nativePopup=CreateFrame("Frame")
    nativePopup.IsProtected=function() return true end
    GamepadSpellFlyout=nativePopup
    wheel.prepare()
    setCombat(true)
    nativePopup:Show()
    click(B,true)
    assert(not wheel.owner and not prepared[11]:IsShown(),"native class wheel prevents opening")
    nativePopup:Hide()
    click(B,true)
    assert(prepared[11]:IsShown())
    click("PADDRIGHT",true)
    equal(wheel.selected,1,"Cheetah")
    click("PADDRIGHT",true)
    equal(wheel.selected,2,"Hawk")
    click("PAD1",true)
    equal(AstraPadWheelKey1:GetAttribute("spell"),13165,"Hawk during combat")
    assert(not wheel.owner and not prepared[11]:IsShown())
    click(B,true)
    click("PADDRIGHT",true)
    nativePopup:Show()
    local _,used=click("PAD1",true)
    equal(used,false,"native popup takes priority without casting")
    assert(not prepared[11]:IsShown())
    nativePopup:Hide()
    click(B,true)
    click("PADDRIGHT",true)
    securely(Frame.Hide,prepared[11]:GetFrameRef("choice-1"))
    local _,used=click("PAD1",true)
    equal(used,false,"invisible selection never casts")
    assert(not prepared[11]:IsShown())
    click(B,true)
    click("PADDRIGHT",true)
    local pad=GetGamePadState
    GetGamePadState=function() return nil end
    local _,used=click("PAD1",true)
    equal(used,false,"no cast after controller disconnect")
    assert(not prepared[11]:IsShown())
    GetGamePadState=pad
    setCombat(false)
    GamepadSpellFlyout=nil
    actions[groupSlot]={"flyout",10}
    wheel.prepare()
    print("PASS: Hunter Cheetah to Hawk, native popup priority, missing highlight and disconnected controller")

    local function open()
        local _,continued = click(B,true)
        equal(continued,false,"suppress ordinary flyout action")
        equal(wheel.owner,10,"custom wheel visible")
        equal(wheel.index,7,"opening slot")
        equal(wheel.mode,"L","opening mode")
        click(B,false)
        equal(wheel.owner,10,"opening key release ignored")
        equal(nav.pick(),"party1","preserve soft selection")
    end
    local function press(key,down,spell)
        local button = _G[assert(binding(key),key)]
        local _,continued = click(key,down)
        equal(continued,spell~=nil,key.." secure action")
        equal(button:GetAttribute("spell"),spell,key.." spell")
        equal(button:GetAttribute("type"),spell and "spell" or nil,key.." action type")
        if spell then
            equal(button:GetAttribute("useOnKeyDown"),down,"physical cast edge")
            equal(wheel.owner,nil,"wheel closed")
        end
    end
    local draw,highlight,err = wheel.openVisual,wheel.highlight,bar.lastError
    local function disarmed(why)
        equal(header:GetAttribute("ap-wheel"),nil,why.." wheel")
        equal(header:GetAttribute("ap-choice"),nil,why.." selection")
        equal(header:GetAttribute("ap-armed"),nil,why.." armed")
        equal(binding(up),nil,why.." camera")
        equal(wheel.owner,nil,why.." display")
        slots(1,"L")
    end
    wheel.openVisual=function() return false end
    click(B,true)
    disarmed("missing anchor")
    wheel.openVisual=function() error("draw failed") end
    click(B,true)
    disarmed("failed paint")
    wheel.openVisual=draw
    open()
    wheel.highlight=function() error("highlight failed") end
    press("PADDRIGHT",true)
    disarmed("failed highlight")
    wheel.highlight,bar.lastError=highlight,err
    open()
    press("PADDRIGHT",true)
    header:GetFrameRef("ap-display"):SetAttribute("visible",nil)
    press("PAD1",true)
    disarmed("wheel hidden before confirm")
    open()
    local other=bar.slotFor(1,"R",7)
    actions[other],actions[groupSlot]=actions[groupSlot],actions[other]
    wheel.prepare()
    disarmed("flyout moved but still available")
    actions[other],actions[groupSlot]=actions[groupSlot],actions[other]
    wheel.prepare()
    for _,event in ipairs({"PLAYER_DEAD","GAME_PAD_DISCONNECTED","PLAYER_LEAVING_WORLD"}) do
        open()
        stick.y=1
        press(up,true)
        fire(event)
        stick.y=0
        disarmed(event)
        local _,continued=click(up,false,"AstraPadWheelKey9")
        equal(continued,false,"late release ignored")
        equal(AstraPadWheelKey9:GetAttribute("type"),nil,"stale axis cannot cast")
    end
    open()
    press("PADDRIGHT",true)
    combat=true -- Lockdown beats the driver and the next physical key.
    fire("GAME_PAD_DISCONNECTED")
    press("PAD1",true)
    disarmed("confirm during combat transition")
    setCombat(false)
    open()
    press("PADDRIGHT",true)
    combat=true
    fire("PLAYER_LEAVING_WORLD")
    setCombat(false)
    disarmed("deferred dismissal on regen")
    print("PASS: failed wheel paint, source movement, death, disconnect, late release, loading and interrupted combat transition disarm inputs")

    open()
    equal(wheel.list.slots[1].spell,689,"highest learned rank")
    equal(wheel.list.slots[3].icon,801,"overridden spell texture")
    assert(not wheel.list.slots[2] and not wheel.list.slots[4] and not wheel.list.slots[5])
    equal(binding("ALT-CTRL-"..up),binding(up),"modifier variants")
    press(up,false)
    stick.y=1
    press(up,true)
    equal(wheel.selected,1,"up highlight")
    stick.y=0
    press(up,false,689)
    slots(1,"L")
    equal(binding(up),nil,"camera keys restored")
    print("PASS: secure spell wheel opens on a grouped slot, skips unavailable spells and casts once on release")

    open()
    stick.x,stick.y=.7,.7
    press(up,true)
    press(right,true)
    equal(wheel.selected,2,"empty diagonal")
    stick.x,stick.y=0,0
    press(up,false)
    press(right,false)
    equal(wheel.owner,10,"no cast on a gap")
    stick.y=1
    press(up,true)
    stick.x,stick.y=.7,.7
    press(right,true)
    stick.x,stick.y=1,0
    press(up,false)
    state(header,"xivtick","idle")
    equal(wheel.selected,3,"sweep to the right")
    stick.x=0
    press(right,false,697)
    open()
    press("PADDRIGHT",true)
    equal(wheel.selected,1,"cycle to first")
    press("PADDRIGHT",true)
    equal(wheel.selected,3,"skip gap")
    press("PAD1",true,697)
    open()
    stick.y=1
    press(up,true)
    press("PADDRIGHT",true)
    state(header,"xivtick","idle")
    equal(wheel.selected,3,"D-pad selection wins until stick centers")
    press("PAD1",true,697)
    stick.y=0
    open()
    stick.y=1
    press(up,true)
    press("PADDRIGHT",true)
    stick.y=0
    press(up,false)
    equal(wheel.selected,3,"return after D-pad input cannot cast")
    stick.y=1
    press(up,true)
    equal(wheel.selected,1,"stick works again after centering")
    stick.y=0
    press(up,false,689)
    open()
    press(B,true)
    equal(wheel.owner,nil,"circle cancels")
    equal(nav.pick(),"party1","cancel preserves selection")
    open()
    actions[groupSlot]={"flyout",99}
    press("PAD1",true)
    equal(wheel.owner,nil,"action replaced during selection")
    local _,used = click(B,true)
    equal(used,false,"unknown group never dispatched to Blizzard")
    equal(wheel.owner,nil,"uncached wheel ignored")
    actions[groupSlot]={"flyout",10}
    print("PASS: diagonal release, rotation, cancellation, stale group guard and D-pad confirmation")

    open()
    trigger(LT,false,"none")
    equal(wheel.owner,10,"wheel survives trigger release")
    equal(binding(B),"AstraPadWheelKey2","cancel overrides soft clear")
    stick.x=1
    state(header,"xivtick","idle")
    equal(wheel.selected,3,"analog selection without axis button")
    stick.x=0
    press("PAD1",true,697)
    equal(nav.pick(),"party1","selection preserved after summon")
    equal(binding(up),nil,"release restores input after bar hides")
    trigger(LT,true,"L")
    open()
    header:SetAttribute("ap-ticks",199)
    state(header,"xivtick","idle")
    equal(wheel.owner,nil,"idle timeout")
    slots(1,"L")
    print("PASS: wheel persists through trigger release, supports explicit confirmation and restores controls on timeout")
    setCombat(true)
end
action(B, "spell", 20, "party1")
action(B, "spell", 10, nil)
action(B, "spell", 20, "party1")
action("PADDUP", "item", 30, "party1")
action("PAD1", "macro", 20, nil)
equal(nav.pick(), "party1", "persistent after heal, attack, heal, item, macro")
trigger(LT, false, "none")
equal(binding(B), "AstraPadNavCancel", "B restored")
print("PASS: soft selection, heal / attack / heal, items, macros, trigger+B")

for _, key in ipairs({LT, RT}) do
    local side = key == LT and "L" or "R"
    trigger(key, true, side)
    slots(1, side)
    trigger(key, false, "none")
    trigger(key, true, "WX" .. side)
    slots(2, side)
    action(B, "spell", 20, "party1")
    trigger(key, false, "none")
end
for _, pair in ipairs({{LT, RT, "L", "LR", 1}, {RT, LT, "R", "RL", 2}}) do
    local a, b, side, mode, extra = unpack(pair)
    trigger(a, true, side)
    trigger(b, true, mode)
    slots("X", extra)
    action(B, "spell", 20, "party1")
    trigger(b, false, side)
    trigger(a, false, "none")
end
trigger(LT, true, "L")
trigger(LT, false, "none")
for i = 1, 5 do state(header, "xivtick", "idle") end
trigger(LT, true, "L")
action(B, "spell", 10, nil)
trigger(LT, false, "none")
print("PASS: hold, double tap, tap timeout, expanded hold in both orders")

do
    setCombat(false)
    wheel.prepare()
    equal(axisMode,"1","removing the last group preserves pre-existing stick settings")
    axisMode="0"
    equal(header:GetAttribute("ap-ready-10"),nil,"removed spell group")
    local slot = bar.slotFor(2,"L",7)
    local previous,once,api = actions[slot],header:GetAttribute("xiv-wxonce"),C_CVar
    C_CVar = nil
    actions[slot] = {"flyout",10}
    wheel.prepare()
    assert(not wheel.axes)
    header:SetAttribute("xiv-wxonce",1)
    trigger(LT,true,"L")
    trigger(LT,false,"none")
    trigger(LT,true,"WXL")
    click(B,true)
    equal(binding("PADRSTICKUP"),nil,"unavailable axis keys stay untouched")
    equal(wheel.mode,"WXL","snapshot before one-shot return")
    equal(bar.state().mode,"L","one-shot returns to held bar")
    click("PADDLEFT",true)
    equal(wheel.selected,3,"reverse cycle starts with last learned spell")
    local confirm = _G[binding("PAD1")]
    click("PAD1",true)
    equal(confirm:GetAttribute("spell"),697,"confirm without stick buttons")
    slots(1,"L")
    trigger(LT,false,"none")
    setCombat(false)
    header:SetAttribute("xiv-wxonce",once)
    C_CVar = api
    axisMode = "1"
    wheel.prepare()
    actions[slot] = previous
    wheel.prepare()
    equal(axisMode,"1","keep a pre-existing gamepad setting")
    axisMode = "0"
    setCombat(true)
    print("PASS: double-tap wheel without axis support, one-shot return and temporary setting ownership")
end

do
    local class, forms = "DRUID", {5487, 783, 768}
    function UnitClass() return class, class end
    function GetNumShapeshiftForms() return #forms end
    function GetShapeshiftFormInfo(i) return nil, false, true, forms[i] end
    local rows = {}
    for _, row in ipairs(app.Options.pages[5]) do rows[row.key] = row end
    local function option(key, value)
        local row = assert(rows[key], key)
        equal(row.apply, "inputs", key .. " reconfigures secure bindings")
        app.Options.setValue(row, value)
    end
    local function pick(key, set)
        trigger(RB, true, "PICK")
        click(key, true)
        trigger(RB, false, "none")
        equal(bar.store().set, set, "saved manual set")
        equal(bar.baseSet(), set, "R1 overrides form")
    end
    local function check(mode, set, side)
        slots(set, side)
        for i = 1, 8 do
            equal(app.CrossbarEdit.actionFor(mode, i), _G["AstraPadPress"..i]:GetAttribute("action"),
                "editor and cast agree on " .. mode .. i)
        end
    end

    equal(app.setting("xhbForms"), true, "forms enabled by default")
    form(header, 1, 3, true)
    equal(bar.baseSet(), 5, "fresh profile follows form from the start")
    setCombat(false)
    option("xhbForms", false)
    equal(app.db().xhbForms, false, "persist explicit opt-out")
    equal(header.formDriver, "0", "disabling forms removes automatic routes")
    form(header, 1, 3, true)
    equal(bar.baseSet(), 1, "disabled while prowling")
    setCombat(false)
    option("xhbForms", true)
    equal(bar.baseSet(), 5, "Prowl inherits Cat by default")
    for page = 1, 4 do
        form(header, page)
        equal(bar.baseSet(), page + 4, "default bonus page " .. page)
    end
    form(header, nil, 1)
    equal(bar.baseSet(), 7, "Bear after powershift without bonus page")
    form(header, nil, 2)
    equal(bar.baseSet(), 1, "travel form leaves manual set alone")
    form(header, nil, 3)
    equal(bar.baseSet(), 5, "Cat after powershift without bonus page")
    option("xhbForm1", 2)
    option("xhbForm2", 0)
    option("xhbForm3", 8)
    option("xhbForm4", 2)
    option("xhbStealthSet", 6)
    form(header)
    setCombat(true)
    pick("PAD1", 3)
    trigger(LT, true, "L")
    form(header, 1, 3)
    check("L", 2, "L")
    option("xhbStealthSet", 8)
    equal(app.setting("xhbStealthSet"), 6, "combat blocks form configuration")
    form(header, 1, 3, true)
    check("L", 6, "L")
    assert(bar.formsSummary():find("stealth override  /  active set 6  /  manual set 3", 1, true))
    form(header, 1, 3)
    check("L", 2, "L")
    assert(bar.formsSummary():find("page 1  /  active set 2  /  manual set 3", 1, true))
    form(header, 1, 3, true)
    check("L", 6, "L")
    action(B, "spell", 20, "party1")
    trigger(RT, true, "LR")
    form(header, 3, 1)
    check("LR", "X", 1)
    trigger(RT, false, "L")
    check("L", 8, "L")
    form(header, 2)
    check("L", 3, "L")
    form(header)
    equal(bar.store().set, 3, "automatic states never overwrite saved set")
    action(B, "spell", 20, "party1")
    trigger(LT, false, "none")
    form(header, 1, 3)
    pick("PAD4", 1)
    form(header, 1, 3)
    equal(bar.baseSet(), 1, "manual selection lasts while in Cat")
    form(header, 4)
    equal(bar.baseSet(), 2, "distinct forms mapped to same set reapply on transition")
    form(header)
    equal(bar.baseSet(), 1, "leave form restores latest manual selection")

    -- Learning Dire Bear changes the stance list, which must be rebuilt
    -- out of combat even if the form did not change again on combat exit.
    forms[4] = 9634
    fire("UPDATE_SHAPESHIFT_FORMS")
    form(header, nil, 4)
    equal(bar.baseSet(), 1, "new stance list deferred in combat")
    setCombat(false)
    equal(bar.baseSet(), 8, "learned Dire Bear fallback after combat")
    form(header)
    app.store("xhbLRBar", "UR")
    assert(bar.refresh())
    setCombat(true)
    trigger(LT, true, "L")
    trigger(RT, true, "LR")
    check("LR", 2, "R")
    form(header, 3)
    check("LR", 1, "R")
    equal(bar.routeSlot("lr", 1), bar.slotFor(1, "R", 1), "view and combat agree on relative routes")
    action(B, "spell", 20, "party1")
    trigger(RT, false, "L")
    trigger(LT, false, "none")
    equal(nav.pick(), "party1", "persistent ally across forms, stealth, and direct picks")
    setCombat(false)
    app.store("xhbLRBar", nil)
    class, forms = "ROGUE", {}
    app.store("xhbForm1", 99)
    app.store("xhbStealthSet", "bad")
    assert(bar.refresh())
    form(header, nil, nil, true)
    equal(bar.baseSet(), 5, "invalid saved sets fall back to Rogue stealth defaults")
    option("xhbForm1", 4)
    equal(bar.baseSet(), 4, "Rogue stealth follows page 1 without a bonus bar")
    option("xhbForms", false)
    equal(bar.baseSet(), 1, "disabling during stealth restores manual set")
    form(header)
    for page = 1, 4 do app.store("xhbForm" .. page, nil) end
    app.store("xhbStealthSet", nil)
    UnitClass, GetNumShapeshiftForms, GetShapeshiftFormInfo = nil, nil, nil
    setCombat(true)
    print("PASS: default-on form and stealth paging, powershift fallback, R1, trigger routes, editor and party selection")
end

-- Rotate every destination through every combo. Keep the four destinations
-- different so a crossed setting, trigger order or side cannot pass by chance.
do
    local combos = {
        {"xhbWXL", "WXL", LT, LT}, {"xhbWXR", "WXR", RT, RT},
        {"xhbLRBar", "LR", LT, RT}, {"xhbRLBar", "RL", RT, LT},
    }
    local destinations = {
        "3R", "5L", "7R", "8L", "X1", "X2", "1L", "1R", "2L", "2R",
        "3L", "4L", "4R", "5R", "6L", "6R", "7L", "8R",
    }
    local function verify(mode, destination)
        local a, b = destination:sub(1, 1), destination:sub(2)
        local set, side = tonumber(a) or a, tonumber(b) or b
        slots(set, side)
        for i = 1, 8 do
            local slot = set == "X" and bar.extraSlot(side, i) or bar.slotFor(set, side, i)
            local label = mode .. " to " .. destination .. " slot " .. i
            equal(bar.routeSlot(mode:lower(), i), slot, label .. " display")
            equal(app.CrossbarEdit.actionFor(mode, i), slot, label .. " editor")
        end
    end
    local function exercise(combo, destination)
        local _, mode, first, second = unpack(combo)
        local side = first == LT and "L" or "R"
        trigger(first, true, side)
        slots(1, side)
        if first == second then trigger(first, false, "none") end
        trigger(second, true, mode)
        verify(mode, destination)
        action(B, "spell", 20, "party1")
        action("PAD1", "spell", 10, nil)
        if first ~= second then
            trigger(second, false, side)
            slots(1, side)
        end
        trigger(first, false, "none")
        equal(bar.baseSet(), 1, mode .. " keeps the base set")
        equal(nav.pick(), "party1", mode .. " keeps the selected ally")
        equal(binding(B), "AstraPadNavCancel", mode .. " restores bare B")
    end
    setCombat(false)
    for offset = 0, #destinations - 1 do
        local routes = {}
        for i, combo in ipairs(combos) do
            routes[i] = destinations[(offset + i - 1) % #destinations + 1]
            app.store(combo[1], routes[i])
        end
        assert(bar.refresh())
        setCombat(true)
        for i, combo in ipairs(combos) do exercise(combo, routes[i]) end
        setCombat(false)
    end

    -- A refresh must replace the active slots before display listeners run,
    -- even without a new trigger edge. Then restore the original assignments.
    trigger(RT, true, "R")
    trigger(LT, true, "RL")
    local watching, displayed = true, nil
    bar.onChange(function()
        if watching then displayed = AstraPadPress8:GetAttribute("action") end
    end)
    for _, combo in ipairs(combos) do app.store(combo[1], nil) end
    assert(bar.refresh())
    watching = false
    equal(displayed, bar.extraSlot(2, 8), "refresh publishes new held action")
    verify("RL", "X2")
    trigger(LT, false, "R")
    trigger(RT, false, "none")
    setCombat(true)
    for i, route in ipairs({"2L", "2R", "X1", "X2"}) do exercise(combos[i], route) end
    print("PASS: all four combos cast and edit each of 18 routes, preserving the base set and ally")
end

local setKeys = {"PAD4", B, "PAD1", "PAD3", "PADDUP", "PADDRIGHT", "PADDDOWN", "PADDLEFT"}
for set, key in ipairs(setKeys) do
    trigger(RB, true, "PICK")
    click(key, true)
    trigger(RB, false, "none")
    equal(bar.baseSet(), set, "set " .. set)
    trigger(RT, true, "R")
    slots(set, "R")
    action(B, "spell", 20, "party1")
    trigger(RT, false, "none")
end
print("PASS: distinct crossbar slots, all 8 set choices and persistent healing across sets")
do
    local lb = "PADLSHOULDER"
    local function shortcuts()
        assert(bar.state().layer)
        equal(binding(B), "GameBags", "bags win over cancel")
        equal(binding("PADDUP"), "GameQuests", "quests win over nav")
        equal(binding("PAD3"), "TOGGLEQUESTLOG", "quest map replaces sheath on either shoulder order")
        equal(binding("PAD4"), "AstraPadShortcutIdle", "missing shortcut cannot pick a set")
        click(B, true)
        click("PADDUP", true)
        equal(bar.baseSet(), 8, "unchanged set")
        equal(nav.pick(), "party1", "unchanged ally")
    end
    local function after()
        assert(not bar.state().layer)
        equal(AstraPadSetKey:GetAttribute("type"), nil, "no target tap after shortcut")
        equal(binding(B), "AstraPadNavCancel", "party cancel restored")
        equal(binding("PADDUP"), "AstraPadNavUp", "party selection restored")
        equal(binding(lb), nil, "standalone L1 stays native")
        equal(binding("PAD3"), nil, "X returns to the game")
    end
    -- R1 first. The secure handler both owns and releases L1.
    trigger(RB, true, "PICK")
    equal(binding(B), "AstraPadPick7", "R1 alone picks set 2")
    trigger(lb, true, "PICK")
    shortcuts()
    trigger(lb, false, "PICK")
    equal(binding(B), "AstraPadPick7", "R1 alone recovers picker")
    equal(binding("PAD3"), "AstraPadPick6", "R1 + X still picks set 4")
    trigger(RB, false, "none")
    after()
    -- L1 first. The native shoulder must receive its own release. The
    -- modifier-consumption click is explicitly up so no action page changes.
    held[4] = true
    trigger(RB, true, "PICK")
    equal(binding(lb), nil, "no theft of native L1 release")
    equal(AstraPadSetKey:GetAttribute("macrotext"), "/click GameLeft LeftButton 0", "L1 consumed on up")
    shortcuts()
    trigger(RB, false, "none")
    held[4] = false
    after()
    -- Lost shoulder release recovered by the state driver's next tick.
    trigger(RB, true, "PICK")
    trigger(lb, true, "PICK")
    held[3], held[4] = false, false
    state(header, "xivtick", "idle")
    equal(bar.state().mode, "none", "recovered lost release")
    after()
    print("PASS: both shoulder orders in combat, modifier release, eight-set picker and soft target retained")
end
click("PADDDOWN", true)
equal(nav.pick(), "party2", "changing selections")
click(B, true)
equal(nav.pick(), nil, "B clears soft selection")
equal(app.Party.marks.party2.soft.shown, false, "B clears highlight")
equal(binding(B), nil, "B released after cancel")
trigger(RT, true, "R")
action(B, "spell", 20, nil)
trigger(RT, false, "none")
print("PASS: changing ally and cancelling with bare B")

-- A window should be able to claim the D-pad and B until it closes.
setCombat(false)
click("PADDDOWN", true)
click("PADDDOWN", true)
local menu = {name = "Bags", bindings = {
    PAD2 = true, PADDUP = true, PADDDOWN = true, PADDLEFT = true, PADDRIGHT = true,
}}
local stack = {}
GamepadSharedUtility = {InputBindingManager = {bindingSetStack = stack}}
do
    local blocked = function() error("Unexpected native hook or event change") end
    local mgr = GamepadSharedUtility.InputBindingManager
    mgr.AddBindingSet, mgr.RemoveSet, mgr.ClearBindings = blocked, blocked, blocked
    GamepadMainActionBarFrame.PageUnit.UnregisterEvent = blocked
    GamepadMainActionBarFrame.PageUnit.RegisterEvent = blocked
    GamepadMainActionBarFrame.PageUnit.InitializeGamepad = blocked
    local savedHook = hooksecurefunc
    hooksecurefunc = blocked
    app.Binds.watch()
    local poll = function() app.Binds.owner:OnUpdate(0.06) end
    local before = serial
    poll()
    poll()
    equal(serial, before, "no writes on unchanged bindings")
    local prev = GamepadMainActionBarFrame.PageUnit.actionBars.shortcutsBar
    GamepadMainActionBarFrame.PageUnit.actionBars.shortcutsBar = nil
    assert(bar.refresh())
    trigger(RB, true, "PICK")
    trigger("PADLSHOULDER", true, "PICK")
    equal(binding(B), "OPENALLBAGS", "fallback bags")
    equal(binding("PADDUP"), "TOGGLEQUESTLOG", "fallback quest log")
    equal(binding("PAD3"), "TOGGLEQUESTLOG", "quest map without a named game bar")
    trigger("PADLSHOULDER", false, "PICK")
    trigger(RB, false, "none")
    GamepadMainActionBarFrame.PageUnit.actionBars.shortcutsBar = prev
    assert(bar.refresh())
    hooksecurefunc = savedHook
    trigger(RB, true, "PICK")
    trigger("PADLSHOULDER", true, "PICK")
    equal(binding(B), "GameBags", "bags ready")
    stack[1] = menu
    poll()
    equal(bar.state().mode, "none", "window ends shortcut input")
    assert(not bar.state().layer and bar.state().window)
    held[3], held[4] = false, false
    before = serial
    poll()
    equal(serial, before, "no rebinding while menu stays open")
    print("PASS: passive gamepad observation, fallback commands and window opening during a chord")
end
for key in pairs(menu.bindings) do equal(binding(key), nil, "window owns " .. key) end
equal(nav.pick(), "party1", "window preserves selection")
setCombat(true)
equal(binding(B), "AstraPadNavCancel", "B restored on pull")
equal(binding("PADDDOWN"), "AstraPadNavDown", "D-pad restored on pull")
setCombat(false)
for key in pairs(menu.bindings) do equal(binding(key), nil, "window owns " .. key .. " after combat") end
stack[1] = nil
app.Binds.observe()
equal(binding(B), "AstraPadNavCancel", "B restored after window")
equal(binding("PADDDOWN"), "AstraPadNavDown", "navigation restored after window")
print("PASS: bag controls yield and restore")

-- Use the editor's real click handlers with a simulated action cursor.
local edit = app.CrossbarEdit
local from, to = bar.slotFor(8, "L", 5), bar.slotFor(8, "L", 8)
actions[from], actions[to] = {"spell", 100}, {"spell", 200}
trigger(LT, true, "L")
click("PADBACK", true)
assert(edit.active, "Trigger + Back should enter edit mode")
click("PAD4", true)
click("PAD1", true)
equal(actions[from][2], 200, "first swapped button")
equal(actions[to][2], 100, "second swapped button")
equal(GetCursorInfo(), nil, "swap leaves cursor empty")
click("PAD4", true)
click("PAD4", true)
trigger(LT, false, "none")
assert(edit.dialog, "Removal requires confirmation")
equal(binding("PADDLEFT"), "AstraPadEditLeft", "editor owns left")
equal(binding(B), "AstraPadEditCancel", "editor owns B")
click(B, true)
equal(actions[from][2], 200, "cancel keeps action")
equal(nav.pick(), "party1", "cancel keeps selection")
click("PADBACK", true)
equal(edit.active, false, "Back exits editor")
equal(binding(B), "AstraPadNavCancel", "restored party cancel")
print("PASS: controller editor, swap, remove confirmation, B priority")

-- A quick release after a real edit must not count as an empty tap. No
-- timer ticks separate entering the editor, selecting and moving the spell.
for i = 1, 5 do state(header, "xivtick", "idle") end
trigger(LT, true, "L")
click("PADBACK", true)
trigger(LT, false, "none")
equal(edit.active, true, "edit remains active after releasing LT")
trigger(LT, true, "L")
equal(binding("PAD4"), "AstraPadEdit5", "source button edited, not cast")
click("PAD4", true)
trigger(LT, false, "none")
equal(edit.source, from, "quick source stays on current set")
trigger(LT, true, "L")
click("PAD1", true)
trigger(LT, false, "none")
equal(actions[from][2], 100, "quick swap restores source")
equal(actions[to][2], 200, "quick swap restores destination")
equal(edit.source, nil, "swap finished")

-- An empty tap still arms the second row, even in edit mode. Use its actual
-- bindings to move from set 2 left to set 2 right without touching set 8.
local wxFrom, wxTo = bar.slotFor(2, "L", 5), bar.slotFor(2, "R", 8)
actions[wxFrom], actions[wxTo] = {"spell", 301}, nil
for _, key in ipairs({LT, RT}) do
    local side = key == LT and "L" or "R"
    trigger(key, true, side)
    trigger(key, false, "none")
    trigger(key, true, "WX" .. side)
    click(key == LT and "PAD4" or "PAD1", true)
    trigger(key, false, "none")
end
equal(actions[wxFrom], nil, "deliberate left double tap selects source")
equal(actions[wxTo][2], 301, "deliberate right double tap moves to second row")
equal(actions[from][2], 100, "double taps leave current set alone")
equal(actions[to][2], 200, "double taps leave destination on current set alone")
click("PADBACK", true)
equal(edit.active, false, "exit after rapid edits")
print("PASS: quick trigger edits keep the current set, empty double taps edit set 2")

-- Enter Options through the actual editor button and exercise its own click
-- handlers. Only the rendering of the menu and the party preview are stubbed.
local options = app.Options
do
    local function tap(key)
        local before = binding(key)
        click(key, true)
        if binding(key) == before then click(key, false) end
    end
    local function modal()
        equal(options.open, true, "options open")
        equal(bar.state().window, true, "bar yields to options")
        for _, key in ipairs({"PAD1", B, "PAD3", "PAD4", "PADBACK", "PADDUP", "PADDDOWN",
                              "PADDLEFT", "PADDRIGHT", LT, RT, "PADLSHOULDER", RB}) do
            for _, variant in ipairs(app.Pad.allVariants(key)) do
                assert((binding(variant) or ""):match("^AstraPadOption_"), "menu lost " .. variant)
            end
        end
        equal(binding("ESCAPE"), "AstraPadOption_cancel", "menu escape")
        equal(nav.pick(), "party1", "menu preserves ally")
        equal(bar.baseSet(), 8, "options keep current set")
    end
    trigger(LT, true, "L")
    click("PADBACK", true)
    equal(edit.active, true, "Back with LT opens editor")
    equal(binding("PAD4"), "AstraPadEdit5", "held Y remains an edit slot")
    trigger(LT, false, "none")
    equal(binding("PAD4"), "AstraPadEditOptions", "bare Y opens options")
    click("PAD4", true)
    equal(edit.active, false, "options take over from editor")
    equal(edit.start(), false, "editor cannot overlap options")
    modal()
    app.Binds.commit()
    tap(LT)
    tap(RT)
    equal(bar.state().mode, "none", "menu consumes triggers")
    tap(RB)
    equal(options.row().key, "xhbWXL", "RB enters trigger routes")
    equal(#options.routes, 18, "all set sides and both extras offered")
    local oldSlot, newSlot = bar.slotFor(2, "L", 7), bar.slotFor(3, "R", 7)
    local oldSpell, newSpell = assert(actions[oldSlot]), assert(actions[newSlot])
    tap("PADDRIGHT")
    tap("ALT-PADDRIGHT")
    tap("PAD1")
    equal(app.setting("xhbWXL"), "3R", "menu remaps double LT")
    equal(app.setting("xhbWXR"), "2R", "double RT unchanged")
    equal(actions[oldSlot], oldSpell, "route changes preserve former destination")
    equal(actions[newSlot], newSpell, "route changes preserve new destination")
    equal(GetCursorInfo(), nil, "no action picked up")
    tap("PADDDOWN")
    equal(options.row().key, "xhbWXR", "down changes row")
    tap("PADDUP")
    modal()
    click("ESCAPE", true)
    equal(options.open, false, "Escape closes options")
    equal(binding("ESCAPE"), nil, "Escape released")
    equal(binding(B), "AstraPadNavCancel", "party cancel restored")
    equal(bar.state().window, false, "bar restored")
    trigger(LT, true, "L")
    trigger(LT, false, "none")
    trigger(LT, true, "WXL")
    slots(3, "R")
    action(B, "spell", 20, "party1")
    trigger(LT, false, "none")
    print("PASS: editor Y opens options, D-pad remaps a route, Escape restores combat and targeting")

    options.toggle(4)
    tap("PAD1")
    equal(options.moving, "xhb", "A opens hotbar mover")
    local x, scale = app.setting("xhbX"), app.setting("xhbScale")
    click("PADDRIGHT", true)
    equal(options.held, "right", "direction repeats while pressed")
    click("PADDRIGHT", false)
    equal(options.held, nil, "release stops repeating")
    equal(app.setting("xhbX"), x + 10, "coarse movement")
    tap("PAD3")
    tap("PADDLEFT")
    tap(RB)
    equal(app.setting("xhbX"), x + 9, "fine movement")
    equal(app.setting("xhbScale"), scale + 1, "fine scaling")
    tap(B)
    equal(app.setting("xhbX"), x, "B restores original position")
    equal(app.setting("xhbScale"), scale, "B restores original scale")
    modal()
    tap("PADLSHOULDER")
    equal(options.page, 3, "LB opens party options")
    equal(not not app.PartyList.testing, false, "real party needs no preview")
    tap("PADLSHOULDER")
    tap("PAD4")
    equal(app.setting("xhbWXL"), "2L", "Y resets only selected route")
    equal(app.CrossbarEdit.actionFor("WXL", 8), bar.slotFor(2, "L", 8), "edit slot after reset")
    modal()
    setCombat(true)
    equal(options.open, false, "combat closes options")
    equal(app.Binds.claims["xhb-options"], nil, "no stale menu claim")
    equal(next(app.Binds.editOwner.bindings), nil, "secure combat handler releases all modal variants")
    equal(binding("ESCAPE"), nil, "Escape free in combat")
    equal(binding("PADBACK"), nil, "Back free in combat")
    equal(binding("PADDDOWN"), "AstraPadNavDown", "navigation available immediately")
    equal(binding(B), "AstraPadNavCancel", "ally can be cleared immediately")
    trigger(RT, true, "R")
    slots(8, "R")
    action(B, "spell", 20, "party1")
    trigger(RT, false, "none")
    setCombat(false)
    equal(binding("ESCAPE"), nil, "menu does not reclaim keys after combat")
    equal(nav.pick(), "party1", "combat interruption preserves ally")
    print("PASS: mover cancellation, route reset and immediate combat recovery from options")
    options.toggle(1)
    click(B, false)
    modal()
    click(B, true)
    modal()
    click(B, false)
    equal(options.open, false, "B closes only on a matched release")
    equal(nav.pick(), "party1", "closing the menu keeps the selected ally")
    print("PASS: no leaked B release or double dismissal after a menu handoff")
end

-- The native spellbook can stay open after assigning a spell. Use its
-- binding set to test the modal handoff, including a delayed recommit.
local spellbook = {name = "Spellbook", bindings = {
    PAD1 = true, PAD2 = true, PADBACK = true, PADDLEFT = true, PADDRIGHT = true,
    PADDUP = true, PADDDOWN = true, PADLTRIGGER = true, PADRTRIGGER = true,
}}
local function checkSpellbook(label)
    app.Binds.commit()
    for key in pairs(spellbook.bindings) do equal(binding(key), nil, label .. " " .. key) end
end
stack[1] = spellbook
checkSpellbook("browsing belongs to spellbook")
local pickups = 0
local function pickupSpell(id)
    pickups = pickups + 1
    cursor = {"spell", id}
end
assert(edit.placeFrom(pickupSpell, {401}, nil, "Test spell"))
app.Binds.commit()
equal(binding(B), "AstraPadEditCancel", "editor owns B after handoff")
equal(binding("PADBACK"), "AstraPadEditKey", "editor owns Back after handoff")
trigger(LT, true, "L")
click("PAD1", true)
trigger(LT, false, "none")
assert(edit.dialog, "An occupied spellbook destination needs confirmation")
app.Binds.commit()
for key, name in pairs({
    PAD1 = "Confirm", PAD2 = "Cancel", PADBACK = "Key", PADDLEFT = "Left", PADDRIGHT = "Right",
}) do
    equal(binding(key), "AstraPadEdit" .. name, "spellbook dialog owns " .. key)
end
click(B, true)
equal(actions[to][2], 200, "cancel keeps existing action")
equal(pickups, 0, "cancel does not pick up a spell")
equal(edit.active, true, "can choose another destination after cancel")
trigger(LT, true, "L")
click("PAD1", true)
trigger(LT, false, "none")
click("PADDLEFT", true)
click("PAD1", true)
equal(pickups, 1, "one explicit spellbook assignment")
equal(actions[to][2], 401, "confirmed replacement in selected slot")
equal(GetCursorInfo(), nil, "replacement leaves an empty cursor")
equal(edit.active, false, "placement exits editor")
checkSpellbook("spellbook owns controls after placement")
assert(edit.placeFrom(pickupSpell, {402}, nil, "Cancelled spell"))
click("PADBACK", true)
equal(edit.active, false, "Back cancels native assignment")
equal(pickups, 1, "Back leaves the spell alone")
checkSpellbook("spellbook owns controls after cancellation")
stack[1] = nil
app.Binds.commit()
equal(binding(B), "AstraPadNavCancel", "closing spellbook restores party cancel")
equal(nav.pick(), "party1", "editing preserves selected ally")
print("PASS: spellbook browsing, editor handoff, replacement dialog, cancel and return")

-- Y opens the slot editor directly, without X's pending spell assignment.
-- Leave the native footer bindings on the stack throughout the edit.
do
    local visible, suspended = true, false
    local footer = {isShown = true}
    local onHide
    local page = {IsVisible = function() return visible end, HookScript = function(_, event, callback)
        assert(event == "OnHide" and not onHide, "only watch the book once")
        onHide = callback
    end}
    PlayerSpellsFrame = {
        SpellBookFrame = page, spellsFrameFooter = footer,
        IsVisible = function() return true end,
    }
    local controls = {
        focusedFrame = PlayerSpellsFrame, shownFrames = {PlayerSpellsFrame},
        IsFrameSuspended = function() return suspended end,
    }
    GamepadMode = {FrameControlsManager = controls}
    GAMEPAD_FACE_TOP = "PAD4"
    spellbook.bindings.PAD4 = true
    stack[1] = {name = "SpellsFrameFooter", bindings = spellbook.bindings}
    app.Binds.commit()
    options.toggle(2)
    app.Binds.commit()
    equal(binding("PAD4"), "AstraPadOption_default", "options retain Y over focused book")
    click(B, true)
    equal(binding("PAD4"), "AstraPadOption_default", "closing press still belongs to AstraPad")
    click(B, false)
    equal(binding("PAD4"), "AstraPadBookEdit", "closing options returns Y to book")
    click("PAD4", true)
    equal(edit.active, true, "bare spellbook Y opens editor")
    equal(edit.outside, nil, "Y does not assign a spell")
    local function selectSource()
        trigger(LT, true, "L")
        click("PAD4", true)
        trigger(LT, false, "none")
        equal(edit.source, from, "LT + Y selects the crossbar slot")
    end
    selectSource()
    click(B, true)
    equal(edit.source, nil, "B clears the selected source")
    equal(edit.active, true, "B with a source keeps the editor open")
    equal(actions[from][2], 100, "cancel leaves source untouched")
    selectSource()
    trigger(LT, true, "L")
    click("PAD1", true)
    trigger(LT, false, "none")
    equal(actions[from][2], 401, "spellbook edit swaps source")
    equal(actions[to][2], 100, "spellbook edit swaps destination")
    equal(GetCursorInfo(), nil, "spellbook edit clears cursor")
    click(B, true)
    equal(edit.active, false, "B without a source exits to spellbook")
    click("PAD4", true)
    equal(edit.active, true, "bare Y reopens editor")
    click(B, true)
    equal(edit.active, false, "B exits repeated edit")
    equal(nav.pick(), "party1", "spellbook B preserves selected ally")
    click("PAD4", true)
    selectSource()
    visible = false
    onHide()
    equal(edit.active, false, "closing the book cancels the editor")
    equal(edit.source, nil, "closing the book clears source")
    equal(actions[from][2], 401, "no swap on close")
    visible = true

    controls.focusedFrame = menu
    stack[2] = {name = "Bags", bindings = {PAD4 = true}}
    app.Binds.commit()
    equal(binding("PAD4"), nil, "other focused menu keeps Y")
    controls.focusedFrame, stack[2] = PlayerSpellsFrame, nil
    visible = false
    app.Binds.commit()
    equal(binding("PAD4"), nil, "hidden spellbook leaves Y alone")
    visible, footer.isShown = true, false
    app.Binds.commit()
    equal(binding("PAD4"), nil, "hidden footer leaves Y alone")
    footer.isShown, suspended = true, true
    app.Binds.commit()
    equal(binding("PAD4"), nil, "suspended book leaves Y alone")
    suspended = false
    app.Binds.commit()
    assert(binding("PAD4"), "focused spellbook restores Y before combat")
    setCombat(true)
    equal(binding("PAD4"), nil, "combat releases spellbook Y")
    setCombat(false)
    assert(binding("PAD4"), "spellbook Y returns after combat")
    GamepadMode, PlayerSpellsFrame, GAMEPAD_FACE_TOP, stack[1] = nil, nil, nil, nil
    spellbook.bindings.PAD4 = nil
    app.Binds.commit()
    equal(binding("PAD4"), nil, "closing spellbook releases Y")
end
print("PASS: spellbook Y edits slots, B cancels or exits, focus and combat release Y")

-- Simulate WoW changing the roster condition with a trigger held.
-- The first heal after a selection expires must be cancelled. A second,
-- deliberate press with no soft pick must reach the native action.
local function expiredHeal(key)
    local button = _G[assert(binding(key))]
    actions[button:GetAttribute("action")] = {"spell",20}
    local unit, executed = click(key,true)
    equal(executed,false,"expired selection cancels one heal")
    equal(unit,nil,"no expired heal recipient")
    click(key,false)
    action(key,"spell",20,nil)
end
setCombat(true)
equal(edit.start(), false, "editor locked during combat")
for i = 1, 5 do state(header, "xivtick", "idle") end
trigger(LT, true, "L")
units.party2 = nil
state(nav.header, "astraroster", "one")
equal(nav.pick(), nil, "group size changed")
slots(8, "L")
expiredHeal(B)
trigger(LT, false, "none")
click("PADDDOWN", true)
click("PADDDOWN", true)
equal(nav.pick(), "party1", "party member before raid")

-- A native shortcut runs if the override is missing. In the absence of a
-- party, both vertical directions must instead consume the click harmlessly.
local food = CreateFrame("Button", "NativeFood")
food:SetScript("OnClick", function() error("Bare D-pad activated native food") end)
local function checkBareDpad(label)
    for _, key in ipairs({"PADDUP", "PADDDOWN"}) do
        local _, executed = click(key, true, food:GetName())
        equal(executed, false, label .. " consumes " .. key)
        equal(nav.pick(), nil, label .. " no party selection")
        equal(nav.pickSample(), nil, label .. " no sample selection")
        equal(binding(B), nil, label .. " no cancel binding")
    end
    for key, command in pairs({PADDLEFT = "/targetenemy 1", PADDRIGHT = "/targetenemy"}) do
        local _, executed = click(key, true)
        equal(executed, true, label .. " executes " .. key)
        local button = _G[binding(key)]
        equal(button:GetAttribute("type"), "macro", label .. " enemy targeting")
        equal(button:GetAttribute("macrotext"), app.Keybinds.cycle(command), label .. " " .. key)
    end
end
units.raid1 = true
state(nav.header, "astraroster", "raid")
equal(nav.pick(), nil, "raid clears selection")
equal(binding(B), nil, "raid clears cancel")
checkBareDpad("raid")
trigger(RT, true, "R")
action("PADDUP", "spell", 10, nil)
expiredHeal("PADDDOWN")
trigger(RT, false, "none")
checkBareDpad("raid after RT")
units.raid1, units.party1 = nil, nil
state(nav.header, "astraroster", "solo")
checkBareDpad("solo in combat")
setCombat(false)
checkBareDpad("solo out of combat")
options.toggle(3)
equal(app.PartyList.testing, true, "solo party options start preview")
click("PADBACK", true)
equal(app.PartyList.testing, false, "closing solo options ends their preview")
checkBareDpad("solo after options")
stack[1] = menu
app.Binds.commit()
for key in pairs(menu.bindings) do equal(binding(key), nil, "solo window owns " .. key) end
stack[1] = nil
app.Binds.commit()
checkBareDpad("solo after closing bags")
trigger(LT, true, "L")
action("PADDUP", "spell", 10, nil)
action("PADDDOWN", "spell", 20, nil)
trigger(LT, false, "none")
checkBareDpad("solo after LT")
state(nav.header, "astraroster", nil)
checkBareDpad("pending roster")
print("PASS: bare up/down block native shortcuts outside parties, menus and triggers still work")
units.party1, units.party2 = true, true
state(nav.header, "astraroster", "two")
fire("GROUP_ROSTER_UPDATE")
click("PADDDOWN", true)
equal(nav.pick(), "player", "party navigation restored")
print("PASS: roster changes with trigger held, raid and solo transitions")

-- A harmless roster event should preserve the selection. Replacing a
-- player at the same slot must drop it as soon as the roster can be read.
click("PADDDOWN", true)
fire("GROUP_ROSTER_UPDATE")
equal(nav.pick(), "party1", "same roster")
guid.party1 = "other-person"
fire("GROUP_ROSTER_UPDATE")
equal(nav.pick(), nil, "same-size roster change")
equal(binding(B), nil, "replacement releases bare B")

-- Preview data may be highlighted but should never redirect a real spell.
equal(app.setting("navConfirm"),false,"A confirmation starts disabled")
app.store("navConfirm", true)
app.Party.samples = {}
for i, unit in ipairs(app.PartyList.UNITS) do
    app.Party.samples[i] = {frame = unit, unit = i == 1 and unit or nil, sample = i > 1 and i or nil}
end
nav.refresh()
click("PADDDOWN", true)
equal(binding("PAD1"), nil, "preview self cannot claim A")
click("PADDDOWN", true)
equal(nav.pickSample(), 2, "sample selection")
equal(app.Party.marks.party1.soft.shown, true, "sample highlight")
equal(binding("PAD1"), nil, "preview sample cannot claim A")
held[buttons.PADLSHOULDER+1] = true
for _, key in ipairs({"PADDUP","PADDDOWN","PADDLEFT","PADDRIGHT"}) do
    local _, executed = click(key, true)
    equal(executed, false, "no hard targeting in preview")
    equal(nav.pickSample(), 2, "preview pick preserved")
end
held[buttons.PADLSHOULDER+1] = false
trigger(LT, true, "L")
action(B, "spell", 20, nil)
trigger(LT, false, "none")
state(nav.header, "astraroster", "solo")
equal(nav.pickSample(), nil, "sample selection cleared")
print("PASS: same-size roster replacement outside combat and safe sample selection")

-- Emulated modifier keys need to reach the same buttons as plain key presses.
app.Party.samples = nil
nav.refresh()
local modifiers = {GamePadEmulateAlt = LT, GamePadEmulateShift = RT}
function GetCVar(key) return modifiers[key] or "NONE" end
do
    local lb, A = "PADLSHOULDER", "PAD1"
    local function shoulder(pressed) held[buttons[lb]+1] = pressed end
    local same, parse = UnitIsUnit, SecureCmdOptionParse
    local current, previous = "enemy", "other"
    function UnitIsUnit(a,b) return a == (b == "target" and current or b) end
    function SecureCmdOptionParse(text)
        if text == "[@target,help] 1; 0" then return UnitExists(current) and "1" or "0" end
        return parse(text)
    end
    local function target(unit)
        if current ~= unit then previous,current = current,unit end
        fire("PLAYER_TARGET_CHANGED")
    end
    local function hard(key, expected)
        local button = _G[assert(binding(key))]
        local unit, fired = click(key, true)
        equal(fired, true, key .. " should fire")
        if key == "PADDLEFT" then
            equal(button:GetAttribute("type"), "macro", "previous uses WoW history")
            equal(button:GetAttribute("macrotext"), "/targetlasttarget", "previous command")
            equal(unit, nil, "previous cannot retain an ally")
            unit = previous
        else
            equal(button:GetAttribute("type"), "target", "hard target action")
            equal(button:GetAttribute("macrotext"), nil, "no stale enemy macro")
        end
        equal(unit, expected, key .. " hard destination")
        target(unit)
        equal(nav.pick(), nil, "hard target clears soft pick")
        equal(binding(A), nil, "jump released")
        equal(binding(B), nil, "cancel released")
    end
    local function idle(key)
        local _, fired = click(key,true)
        equal(fired, false, key .. " cannot hard target here")
        local button = _G[binding(key)]
        equal(button:GetAttribute("unit"), nil, "no stale unit")
        equal(button:GetAttribute("type"), nil, "no stale hard action")
    end
    equal(binding(A), nil, "A jumps without a pick")
    equal(binding(lb), nil, "LB is still native")
    shoulder(true)
    idle("PADDRIGHT")
    hard("PADDLEFT","other")
    hard("PADDLEFT","enemy")
    hard("PADDUP","party2")
    hard("PADDDOWN","player")
    target("party1")
    hard("PADDDOWN","party2")
    target("enemy")
    app.PartyList.order = {3,2,1,4,5}
    nav.syncOrder()
    setCombat(true)
    hard("PADDDOWN","party2")
    hard("PADDDOWN","party1")
    hard("PADDDOWN","player")
    hard("PADDDOWN","party2")
    hard("PADDUP","player")
    hard("PADDLEFT","party2")
    hard("PADDUP","player")
    target("enemy")
    hard("PADDDOWN","party2")
    units.party1 = nil
    hard("PADDDOWN","player")
    units.party1 = true
    shoulder(false)
    target("enemy")
    click("PADDDOWN",true)
    equal(binding(A),"AstraPadNavConfirm","optional party confirm")
    click(B,true)
    equal(binding(A),nil,"cancel releases A")
    click("PADDDOWN",true)
    shoulder(true)
    hard("PADDRIGHT","party2")
    idle("PADDRIGHT")
    hard("PADDLEFT","enemy")
    shoulder(false)
    click("PADDDOWN",true)
    click("PADDDOWN",true)
    hard(A,"party1")
    click("PADDDOWN",true)
    shoulder(true)
    hard(A,"player")
    shoulder(false)
    click("PADDDOWN",true)
    units.party2 = nil
    local _, executed = click(A,true)
    equal(executed,false,"departed ally not targeted")
    equal(binding(A),nil,"invalid pick releases A")
    equal(binding(B),nil,"invalid pick releases B")
    units.party2 = true
    for _, mode in ipairs({"solo","raid"}) do
        state(nav.header,"astraroster",mode)
        shoulder(true)
        for _,k in ipairs({"PADDUP","PADDDOWN","PADDLEFT","PADDRIGHT"}) do idle(k) end
        shoulder(false)
    end
    state(nav.header,"astraroster","two")
    setCombat(false)
    app.PartyList.order = nil
    nav.syncOrder()
    target("enemy")
    app.store("partyGrow","up")
    nav.refresh()
    shoulder(true)
    hard("PADDDOWN","party2")
    hard("PADDUP","player")
    shoulder(false)
    app.store("partyGrow",nil)
    nav.refresh()
    print("PASS: live hard targets, sorted and reversed party cycling, self, previous, promotion and invalid picks")

    click("PADDDOWN",true)
    click("PADDDOWN",true)
    equal(binding(A),"AstraPadNavConfirm","A confirms this pick")
    local confirm
    for _, row in ipairs(options.pages[3]) do
        if row.key == "navConfirm" then confirm = row end
    end
    options.setValue(assert(confirm),false)
    equal(binding(A),nil,"disabled A jumps")
    equal(nav.pick(),"party1","toggling confirm preserves pick")
    options.setValue(confirm,true)
    equal(binding(A),"AstraPadNavConfirm","enabling A preserves pick")
    app.store("xhbWX8",false)
    assert(bar.refresh())
    trigger(LT,true,"L")
    trigger(LT,false,"none")
    trigger(LT,true,"WXL")
    click("PADDUP",true)
    equal(nav.pick(),"player","four-slot double tap can select with arrows")
    action(A,"spell",20,"player")
    action(B,"spell",20,"player")
    trigger(LT,false,"none")
    equal(binding(A),"AstraPadNavConfirm","double tap releases A")
    click("PADDDOWN",true)
    app.store("xhbWX8",nil)
    modifiers.GamePadEmulateCtrl = lb
    assert(bar.refresh())
    equal(binding("CTRL-PAD1"),nil,"modified A stays with the game")
    equal(binding("CTRL-PADDUP"),"AstraPadNavUp","emulated shoulder arrow")
    stack[1] = {name="Test", bindings={PAD1=true, PADDUP=true}}
    app.Binds.commit()
    equal(binding(A),nil,"window owns A")
    equal(binding("CTRL-PADDUP"),nil,"window owns modified arrow")
    stack[1] = nil
    app.Binds.commit()
    options.toggle(3)
    assert(binding(A):match("^AstraPadOption_"))
    assert(binding("CTRL-PADDUP"):match("^AstraPadOption_"))
    click("PADBACK", true)
    equal(binding(A),"AstraPadNavConfirm","confirm restored after options")
    setCombat(true)
    shoulder(true)
    held[buttons[RB]+1] = true
    trigger("CTRL-"..RB,true,"PICK")
    equal(binding("CTRL-PADDUP"),"GameQuests","LB first: shortcuts beat targeting")
    held[buttons[RB]+1] = false
    trigger("CTRL-"..RB,false,"none")
    shoulder(false)
    trigger(RB,true,"PICK")
    trigger(lb,true,"PICK")
    equal(binding("CTRL-PADDUP"),"GameQuests","RB first: shortcuts beat targeting")
    trigger(lb,false,"PICK")
    trigger(RB,false,"none")
    shoulder(true)
    trigger(LT,true,"L")
    action("ALT-CTRL-PADDUP","spell",20,"party1")
    action("ALT-CTRL-PAD1","spell",10,nil)
    trigger(LT,false,"none")
    shoulder(false)
    trigger(RT,true,"R")
    shoulder(true)
    action("CTRL-SHIFT-PADDDOWN","spell",20,"party1")
    trigger(RT,false,"none")
    equal(nav.pick(),"party1","shortcuts and actions preserve the ally")
    hard("CTRL-PADDRIGHT","party1")
    shoulder(false)
    setCombat(false)
    modifiers.GamePadEmulateCtrl = nil
    options.setValue(confirm,false)
    equal(binding("CTRL-PADDUP"),nil,"removed modifier releases arrow")
    target("enemy")
    UnitIsUnit, SecureCmdOptionParse = same, parse
    for _=1,5 do state(header,"xivtick","idle") end
    print("PASS: optional A, native LB+A, modifier priority, both shoulder orders, triggers and windows")
end

-- WoW can leave its active page on a shortcut bar after Stealth. Bare
-- face buttons must still reach the named buttons on the normal page.
do
    local page = GamepadMainActionBarFrame.PageUnit
    local oldTop, oldActive, oldKey, oldActions = page.actionBars.topBar, page.activeBar, GetBindingKey, actions
    local top, keys = {}, {}
    local previousWrap, friendly, hostile = SecureHandlerWrapScript, {}, {}
    local function pageButton(name)
        local b = CreateFrame("Button",name)
        function b:IsVisible() return self.shown == true end
        function b:visible(on)
            self.shown = on
            self[on and "OnShow" or "OnHide"](self)
        end
        return b
    end
    friendly[8], hostile[8] = pageButton("NativeFriendly8"), pageButton("NativeHostile8")
    function friendly:GetActionButtonByIndex(i) return self[i] end
    hostile.GetActionButtonByIndex = friendly.GetActionButtonByIndex
    function SecureHandlerWrapScript(button, event, owner, before, after)
        if button == friendly[8] or button == hostile[8] then
            assert(not button[event],"duplicate native page wrapper")
            local f = snippet(before,event)
            button[event] = function(self) f(self,owner) end
            return
        end
        return previousWrap(button,event,owner,before,after)
    end
    page.actionBars.friendlyTargetingBar, page.actionBars.hostileTargetingBar = friendly, hostile
    for i, key in ipairs({"PADDLEFT","PADDUP","PADDRIGHT","PADDDOWN","PAD3","PAD4","PAD2","PAD1"}) do
        top[i] = CreateFrame("Button", "NativeTop" .. i)
        keys["GAMEPADACTIONBUTTON" .. i] = key
    end
    function top:GetActionButtonByIndex(i) return self[i] end
    function GetBindingKey(command)
        if command == "GAMEPADACTIONBUTTON5" then return "F",keys[command],"CTRL-PAD3" end
        return keys[command] or oldKey(command)
    end
    page.actionBars.topBar, page.activeBar, actions = top, top, {}
    assert(bar.refresh())
    local function normal()
        equal(binding("PAD1"), "NativeTop8", "Jump on the normal page")
        equal(binding("PAD3"), "NativeTop5", "Interact on the normal page")
        equal(binding("PADDUP"), "AstraPadNavUp", "party navigation beats native food")
    end
    normal()
    equal(binding("F"),nil,"keyboard shortcut left alone")
    equal(binding("CTRL-PAD3"),nil,"modifier variant left alone")
    local oldBinding, before = GetBindingAction,serial
    function GetBindingAction(key,overrides)
        if overrides and binding(key) then return "CLICK "..binding(key)..":LeftButton" end
        return oldBinding(key,overrides)
    end
    assert(bar.faceStatus():match("Mode none.*WoW topBar.*normal.*normal"),"report normal button destinations")
    fire("UPDATE_BINDINGS")
    equal(serial,before,"unchanged native mapping causes no new bindings")
    print("PASS: normal button restoration respects secondary bindings and skips unchanged overrides")
    for _, fight in ipairs({false,true}) do
        setCombat(fight)
        friendly[8]:visible(true)
        equal(binding("PAD1"),nil,"L1 + Cross still reaches native self target")
        hostile[8]:visible(true)
        friendly[8]:visible(false)
        equal(binding("PAD3"),nil,"other native shoulder stays in control")
        hostile[8]:visible(false)
        normal()
        friendly[8]:visible(true)
        trigger(LT,true,"L")
        friendly[8]:visible(false)
        equal(binding("PAD1"),"AstraPadPress8","shoulder release under a held trigger")
        action("PAD3","spell",10,nil)
        trigger(LT,false,"none")
        normal()
    end
    setCombat(false)
    local previousWheels, popup = app.ClassWheels, {}
    app.ClassWheels = {current=function() return popup end, observe=function() return popup end}
    app.Binds.observe()
    equal(binding("PAD1"),nil,"native wheel gets confirmation")
    equal(binding("PAD3"),nil,"native wheel gets interact")
    app.ClassWheels = previousWheels
    app.Binds.observe()
    normal()
    options.toggle(1)
    assert(binding("PAD1"):match("^AstraPadOption_"),"options take priority")
    click("PADBACK",true)
    normal()
    print("PASS: native shoulders, held actions, class wheel and options take priority over normal buttons")
    keys.GAMEPADACTIONBUTTON8,keys.GAMEPADACTIONBUTTON5 = "PAD3","PAD1"
    fire("UPDATE_BINDINGS")
    equal(binding("PAD3"),"NativeTop8","rebind follows actual WoW index")
    setCombat(true)
    keys.GAMEPADACTIONBUTTON8,keys.GAMEPADACTIONBUTTON5 = "PAD1","PAD3"
    fire("UPDATE_BINDINGS")
    equal(binding("PAD3"),"NativeTop8","protected changes deferred")
    setCombat(false)
    normal()
    for _, first in ipairs({LT,RT}) do
        local second = first == LT and RT or LT
        local side, both = first == LT and "L" or "R", first == LT and "LR" or "RL"
        trigger(first,true,side)
        trigger(second,true,both)
        state(header,"xivmods","LR")
        equal(binding("PAD1"),"AstraPadPress8","held combo owns Jump")
        assert(bar.faceStatus():match("Mode "..both..".*AstraPadPress8.*AstraPadPress6"),"report active held actions")
        action("PAD3","spell",1784,nil)
        state(header,"xivform","15")
        page.activeBar = gameBar
        trigger(RB,true,both)
        trigger(RB,false,both)
        trigger(second,false,side)
        trigger(first,false,"none")
        state(header,"xivform","0")
        state(header,"xivtick","idle")
        normal()
        equal(page.activeBar,gameBar,"leave WoW's page untouched")
        assert(bar.faceStatus():match("Mode none.*WoW shortcutsBar.*normal.*normal"),"distinguish a stale native page")
        state(header,"xivmods","none")
        page.activeBar = top
    end
    app.store("navConfirm",true)
    nav.updateConfirm()
    click("PADDDOWN",true)
    equal(binding("PAD1"),"AstraPadNavConfirm","selected ally gets Jump")
    friendly[8]:visible(true)
    friendly[8]:visible(false)
    equal(binding("PAD1"),"AstraPadNavConfirm","targeting page release preserves soft confirmation")
    stack[1] = {name="Bags",bindings={PAD1=true,PAD3=true,PADDUP=true}}
    app.Binds.observe()
    for key in pairs(stack[1].bindings) do equal(binding(key),nil,"window owns "..key) end
    stack[1] = nil
    app.Binds.observe()
    equal(binding("PAD1"),"AstraPadNavConfirm","restore ally confirmation after window")
    equal(binding("PAD3"),"NativeTop5","restore Interact after window")
    click(B,true)
    normal()
    app.store("navConfirm",false)
    nav.updateConfirm()
    page.actionBars.friendlyTargetingBar, page.actionBars.hostileTargetingBar = nil, nil
    SecureHandlerWrapScript = previousWrap
    page.actionBars.topBar, page.activeBar, GetBindingKey, actions = oldTop, oldActive, oldKey, oldActions
    GetBindingAction = oldBinding
    assert(bar.refresh())
    equal(binding("PAD1"),nil,"missing normal page releases Jump")
    equal(binding("PAD3"),nil,"missing normal page releases Interact")
    friendly[8]:visible(true)
    friendly[8]:visible(false)
    equal(binding("PAD3"),nil,"late native page close leaves missing targets alone")
    print("PASS: named native Jump and Interact survive both Stealth orders and yield to windows and party selection")
end
assert(bar.refresh())
click("PADDDOWN", true)
click("PADDDOWN", true)
trigger(RB, true, "PICK")
trigger("PADLSHOULDER", true, "PICK")
for _, prefix in ipairs({"", "ALT-", "SHIFT-", "ALT-SHIFT-"}) do
    equal(binding(prefix.."PAD3"), "TOGGLEQUESTLOG", "quest map with "..prefix)
end
trigger("PADLSHOULDER", false, "PICK")
trigger(RB, false, "none")
print("PASS: shoulder quest map uses the compact quest log command with emulated modifiers")
trigger(LT, true, "L")
state(header, "xivmods", "L")
action("ALT-PAD2", "spell", 20, "party1")
trigger(RT, true, "LR")
state(header, "xivmods", "LR")
action("ALT-SHIFT-PAD2", "spell", 20, "party1")
trigger(LT, false, "R")
state(header, "xivmods", "R")
action("SHIFT-PAD2", "spell", 20, "party1")
trigger(RT, false, "none")
state(header, "xivmods", "none")
print("PASS: modifier-prefixed controller bindings")

-- Enter combat while editing. A held input must go back to normal actions.
trigger(RT, true, "R")
click("PADBACK", true)
equal(binding(B), "AstraPadEdit7", "trigger+B while editing")
setCombat(true)
equal(edit.active, false, "fight stops editing")
equal(binding(B), "AstraPadPress7", "trigger+B after pull")
action(B, "spell", 20, "party1")
trigger(RT, false, "none")
equal(binding(B), "AstraPadNavCancel", "B returned to party during combat")
equal(binding("PADDDOWN"), "AstraPadNavDown", "D-pad returned to party during combat")
equal(binding("ESCAPE"), nil, "no editor override on Escape during combat")
equal(binding("PADBACK"), nil, "no editor override on Back during combat")
click("PADDDOWN", true)
equal(nav.pick(), "party2", "switching allies after interrupted edit")
click(B, true)
equal(nav.pick(), nil, "cancel after interrupted edit")
click("PADDUP", true)
setCombat(false)
equal(binding(B), "AstraPadNavCancel", "party cancel restored after fight")
print("PASS: combat interrupting an edit")

-- A cached Alt+Shift sample can outlive both trigger-up events. Replaying
-- it after a form change must never give Square the Stealth slot again.
do
    local original, execute = actions, SecureHandlerExecute
    actions = {}
    for _, inFight in ipairs({false,true}) do
        setCombat(inFight)
        if inFight then SecureHandlerExecute = function() error("insecure combat recovery") end end
        for _, first in ipairs({LT,RT}) do
            local second = first == LT and RT or LT
            local side, both = first == LT and "L" or "R", first == LT and "LR" or "RL"
            local function stealth()
                trigger(first,true,side)
                state(header,"xivmods",side)
                trigger(second,true,both)
                state(header,"xivmods","LR")
                action("PAD3","spell",1784,nil)
                state(header,"xivform","15")
                trigger(RB,true,both)
                trigger(RB,false,both)
            end
            local function free()
                equal(bar.state().mode,"none","released combo stays idle")
                for _, key in ipairs({"PAD1","PAD3","ALT-SHIFT-PAD1","ALT-SHIFT-PAD3"}) do
                    equal(binding(key),nil,"return jump and interact to WoW on "..key)
                end
                state(header,"xivmods","none")
            end
            stealth()
            trigger(second,false,side)
            trigger(first,false,"none")
            state(header,"xivtick","idle")
            state(header,"xivform","0")
            free()

            stealth()
            held[buttons[second]+1] = false
            state(header,"xivtick","idle")
            equal(bar.state().mode,side,"only the physical trigger stays active")
            held[buttons[first]+1] = false
            state(header,"xivtick","idle")
            equal(header:GetAttribute("state-xivtick"),"tick","recheck stale single modifier")
            state(header,"xivtick","idle")
            free()
            state(header,"xivform","0")

            stealth()
            held[buttons[first]+1],held[buttons[second]+1] = false,false
            state(header,"xivform","0")
            free()

            stealth()
            held[buttons[first]+1],held[buttons[second]+1] = false,false
            local _, fired = click("PAD3",true)
            equal(fired,false,"an already-dispatched Square cannot recast the old slot")
            free()
            state(header,"xivform","0")
        end
        SecureHandlerExecute = execute
    end
    setCombat(false)
    actions = original
    print("PASS: both Stealth combo orders release Jump and Interact after R1, late modifiers and missing trigger releases")
end

do
    local read, original = GetGamePadState, actions
    actions = {}
    for _, key in ipairs({LT,RT}) do
        local side = key == LT and "L" or "R"
        trigger(key,true,side)
        GetGamePadState = function() return nil end
        action("PAD1","spell",10,nil)
        GetGamePadState = read
        trigger(key,false,"none")
    end
    actions = original
    print("PASS: a missing pad sample during a face press does not cancel a valid held spell")
end

-- A swallowed LT release can precede the last emulated modifier update.
-- The final secure tick still sees Alt. The modifier state driver must
-- reconcile both physical buttons even when the combat watcher cannot.
do
    local execute = SecureHandlerExecute
    equal(binding("PAD3"), nil, "idle X belongs to WoW")
    setCombat(true)
    SecureHandlerExecute = function() error("insecure combat recovery") end
    for _, key in ipairs({LT,RT}) do
        local side = key == LT and "L" or "R"
        trigger(key, true, side)
        state(header, "xivmods", side)
        state(header, "xivmods", "none")
        equal(bar.state().mode, side, "held trigger wins over missing modifier")
        state(header, "xivmods", side)
        held[buttons[key]+1] = false
        state(header, "xivtick", "idle")
        equal(binding("PAD3"), "AstraPadPress6", "modifier still held")
        state(header, "xivmods", "none")
        equal(bar.state().mode, "none", "late release recovers in combat")
        equal(binding("PAD3"), nil, "bare X restored")
        equal(binding(B), "AstraPadNavCancel", "soft cancel restored")
        bar.watcher:OnUpdate(0.3)
    end
    SecureHandlerExecute = execute
    setCombat(false)
    app.store("xhbActivation","toggle")
    assert(bar.refresh())
    trigger(LT, true, "L")
    state(header, "xivmods", "L")
    action("PAD3","spell",10,nil)
    trigger(LT, false, "L")
    state(header, "xivmods", "none")
    equal(bar.state().mode,"L","explicit toggle latch preserved")
    trigger(LT,true,"none")
    trigger(LT,false,"none")
    for i=1,5 do state(header,"xivtick","idle") end
    app.store("xhbActivation",nil)
    assert(bar.refresh())
    print("PASS: late trigger modifier restores bare X and B during combat and leaves intentional latches intact")
end

do
    local set,index = bar.state().set,buttons[RB]
    trigger(RB,true,"PICK")
    held[index+1],buttons[RB] = false,nil
    fire("GAME_PAD_DISCONNECTED")
    state(header,"xivtick","idle")
    buttons[RB] = index
    fire("GAME_PAD_CONNECTED")
    equal(bar.state().mode,"none","missing shoulder releases picker")
    equal(bar.state().set,set,"disconnect never steps set")
    equal(binding("PAD3"),nil,"reconnect returns X")
    print("PASS: set picker drops bindings when a controller disconnects without R1-up or an index")
end

do
    local set = bar.state().set
    for _, key in ipairs({RB,LT,RT}) do
        local index = buttons[key]
        buttons[key] = nil
        fire("GAME_PAD_DISCONNECTED")
        trigger(key,true,key == RB and "PICK" or key == LT and "L" or "R")
        state(header,"xivtick","idle")
        -- The key-up was lost while the controller mapping was unavailable.
        buttons[key],held[index+1] = index,false
        fire("GAME_PAD_CONNECTED")
        for i=1,2 do
            if header:GetAttribute("state-xivtick") == "tick" then state(header,"xivtick","idle") end
        end
        equal(bar.state().mode,"none","reconnect detects lost "..key.." up")
        equal(bar.state().set,set,"reconnect does not advance set")
        equal(binding("PAD1"),nil,"reconnect restores jump")
    end
    print("PASS: reconnect restarts release checks for shoulder and trigger presses made without an index")
end

-- Device events must update the protected copies of the physical indices,
-- even if the player pinned their glyph style to a different controller.
do
    local lb, oldHints = "PADLSHOULDER", app.setting("buttonHints")
    app.store("buttonHints", "shapes")
    local writes, indices = 0, 0
    function header:SetAttribute(key, value)
        writes = writes+1
        if key:match("^xiv%-%w+%-index$") then
            assert(not combat, "protected controller mapping changed during combat")
            indices = indices+1
        end
        Frame.SetAttribute(self,key,value)
    end
    local previousSerial = serial
    fire("GAME_PAD_CONNECTED")
    equal(writes,0,"unchanged reconnect skips secure writes")
    equal(serial,previousSerial,"unchanged reconnect keeps bindings")
    buttons[LT],buttons[RT] = 1,0
    fire("GAME_PAD_ACTIVE_CHANGED")
    equal(writes,2,"only swapped triggers updated")
    equal(header:GetAttribute("xiv-lt-index"),2,"LT follows active device")
    equal(header:GetAttribute("xiv-rt-index"),1,"RT follows active device")
    trigger(LT,true,"L")
    trigger(RT,true,"LR")
    trigger(LT,false,"R")
    trigger(RT,false,"none")
    buttons[RB],buttons[lb] = 3,2
    fire("GAME_PAD_CONFIGS_CHANGED")
    equal(indices,4,"only swapped shoulders updated")
    trigger(RB,true,"PICK")
    equal(bar.state().layer,false,"right shoulder only")
    trigger(lb,true,"PICK")
    equal(bar.state().layer,true,"both remapped shoulders")
    trigger(lb,false,"PICK")
    trigger(RB,false,"none")
    buttons[lb] = nil
    fire("GAME_PAD_DISCONNECTED")
    equal(header:GetAttribute("xiv-l1-index"),0,"missing shoulder drops old index")
    buttons[lb] = 2
    fire("GAME_PAD_CONNECTED")
    equal(header:GetAttribute("xiv-l1-index"),3,"shoulder reconnected")
    print("PASS: unchanged reconnect 0 secure writes, swapped triggers 2, swapped shoulders 2 with fixed labels")

    indices = 0
    setCombat(true)
    buttons[LT],buttons[RT] = 5,6
    fire("GAME_PAD_ACTIVE_CHANGED")
    buttons[RB],buttons[lb] = 2,3
    fire("GAME_PAD_CONFIGS_CHANGED")
    equal(app.Pad.index(LT),6,"watcher may see an intermediate index")
    buttons[LT],buttons[RT] = 0,1
    equal(header:GetAttribute("xiv-lt-index"),2,"preserve protected values during combat")
    equal(indices,0,"no combat writes")
    setCombat(false)
    equal(indices,4,"latest device mapping applied once")
    equal(header:GetAttribute("xiv-lt-index"),1,"latest LT index")
    equal(header:GetAttribute("xiv-rt-index"),2,"latest RT index")
    equal(header:GetAttribute("xiv-r1-index"),3,"latest R1 index")
    equal(header:GetAttribute("xiv-l1-index"),4,"latest L1 index")
    trigger(RT,true,"R")
    trigger(LT,true,"RL")
    trigger(LT,false,"R")
    trigger(RT,false,"none")
    header.SetAttribute = nil
    app.store("buttonHints", oldHints)
    print("PASS: controller changes during combat defer all four protected indices and use the final mapping")
end

do
    local originalAfter, originalActions, originalHas = C_Timer.After, actions, HasAction
    local pending, checks, writes = nil, 0, 0
    actions = {}
    C_Timer.After = function(delay, fn)
        assert(delay==0 and not pending, "expected just one next-frame scan")
        pending = fn
    end
    local function flush()
        local fn = assert(pending, "no scan queued")
        pending = nil
        fn()
    end
    function HasAction(slot)
        assert(not combat, "cycle scanned in combat")
        checks = checks+1
        return originalHas(slot)
    end
    function header:SetAttribute(key, value)
        if key:match("^xiv%-cycle%-") then
            assert(not combat, "cycle updated in combat")
            writes = writes+1
        end
        Frame.SetAttribute(self,key,value)
    end
    local function burst()
        for i=1,10 do fire("ACTIONBAR_SLOT_CHANGED") end
    end
    burst()
    equal(checks,0,"slot changes wait until next frame")
    flush()
    equal(checks,128,"one full empty-layout scan")
    equal(header:GetAttribute("xiv-cycle-all-n"),0,"empty cycle")
    writes = 0
    burst()
    flush()
    equal(writes,0,"unchanged empty cycle skips secure writes")
    print("PASS: ten slot changes cost 128 action checks in one scan, unchanged cycles write 0 attributes")

    local first, last = bar.slotFor(1,"L",1), bar.slotFor(8,"R",8)
    burst()
    actions[first],actions[last] = {"spell",10},{"spell",20}
    flush()
    equal(header:GetAttribute("xiv-cycle-all-2"),8,"reads final slot contents")
    burst()
    setCombat(true)
    checks,writes = 0,0
    actions[first] = nil
    flush()
    burst()
    equal(pending,nil,"no timer scheduled during lockdown")
    equal(checks,0,"lockdown overtook queued scan")
    equal(writes,0,"lockdown blocks cycle writes")
    setCombat(false)
    equal(checks,128,"only one catch-up scan")
    equal(header:GetAttribute("xiv-cycle-all-1"),8,"remaining set moves up")
    equal(header:GetAttribute("xiv-cycle-all-2"),nil,"removed stale second set")
    equal(header:GetAttribute("xiv-cycle-drawn-n"),0,"drawn list cleared")
    equal(header:GetAttribute("xiv-cycle-sheathed-1"),8,"sheathed list refreshed")

    setCombat(true)
    checks = 0
    actions[last] = nil
    burst()
    equal(pending,nil,"combat-only edits need no timer")
    setCombat(false)
    equal(checks,128,"combat-only edits are retained until combat ends")
    equal(header:GetAttribute("xiv-cycle-all-n"),0,"last set removed")
    actions[last] = {"spell",20}
    burst()
    checks = 0
    assert(bar.refresh())
    flush()
    equal(checks,128,"full refresh satisfies pending work")
    equal(header:GetAttribute("xiv-cycle-all-1"),8,"full refresh uses final action contents")
    C_Timer.After,actions,HasAction = originalAfter,originalActions,originalHas
    header.SetAttribute = nil
    assert(bar.configureCycle())
    print("PASS: queued edits survive combat, stale set entries clear, full refresh avoids a second scan")
end

do
    app.store("navKeep",false)
    nav.refresh()
    click("PADDDOWN",true)
    click("PADDDOWN",true)
    trigger(LT,true,"L")
    action("PAD3","macro",20,nil)
    equal(nav.pick(),"party1","macro preserves single-use pick")
    held[buttons[RT]+1] = true
    actions[bar.extraSlot(1,6)] = {"spell",20}
    equal(click("PAD3",true),"party1","single-use pick on a fast combination")
    equal(nav.pick(),nil,"clear only after the actual heal")
    equal(AstraPadPress6:GetAttribute("unit"),nil,"single-use override cleared")
    held[buttons[RT]+1] = false
    click("PAD3",false)
    trigger(LT,false,"none")
    app.store("navKeep",nil)
    nav.refresh()
    print("PASS: one-shot soft selection follows the synchronized action and clears after a helpful press")
end

do
    local originalRun, originalKeys = header.RunAttribute, app.Binds.gameKeys
    local applies, scans = 0,0
    function header:RunAttribute(name,...)
        if name == "xiv-apply" then applies = applies+1 end
        return originalRun(self,name,...)
    end
    function app.Binds.gameKeys()
        scans = scans+1
        return originalKeys()
    end
    modifiers.GamePadEmulateCtrl = "PADLSHOULDER"
    assert(bar.refresh())
    trigger(LT,true,"L")
    local function once(fn,cancel,label)
        applies,scans = 0,0
        fn()
        equal(applies,1,label.." held bar reapplied once")
        equal(scans,1,label.." game key scan")
        equal(binding("ALT-PAD2"),cancel,label.." modifier plus Circle")
        equal(binding("PAD2"),cancel,label.." bare Circle")
    end
    once(edit.start,"AstraPadEdit7","enter")
    once(edit.stop,"AstraPadPress7","leave")
    once(bar.refresh,"AstraPadPress7","refresh")
    action("PAD3","spell",10,nil)
    trigger(LT,false,"none")
    modifiers.GamePadEmulateCtrl = nil
    header.RunAttribute,app.Binds.gameKeys = nil,originalKeys
    assert(bar.refresh())
    print("PASS: editor transitions and hotbar refresh make one key scan and apply the held bar once, last")
end

do
    local logged, reads, snapshots = app.setting("eventLog"), 0, 0
    local originalHeld, originalBinding = app.Log.held, GetBindingAction
    app.Log.held = function()
        snapshots = snapshots+1
        return originalHeld()
    end
    function GetBindingAction(...)
        reads = reads+1
        return originalBinding(...)
    end
    app.Log.open()
    local function pressAndWatch()
        trigger(LT,true,"L")
        click("PAD3",true)
        click("PAD3",false)
        bar.watcher:OnUpdate(0.3)
        trigger(LT,false,"none")
    end
    app.store("eventLog",false)
    pressAndWatch()
    equal(snapshots,0,"no debug snapshots for triggers, actions or watcher")
    equal(reads,0,"no lost-key scan with logging off")
    app.store("eventLog",true)
    pressAndWatch()
    assert(snapshots>0 and app.Log.store.head>0,"logging is live after enabling it")
    equal(reads,8,"debug watcher scans all eight keys")
    app.store("eventLog",logged)
    app.Log.held, GetBindingAction = originalHeld, originalBinding
    print("PASS: logging off skips all debug snapshots and binding reads, logging on restores 8 watcher reads")
end
