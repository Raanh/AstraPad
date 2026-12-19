-- Run lua tests/party.lua from the project root using Lua 5.1.
-- Use the shipped party UI, event dispatcher, and selection snippets. Mock the
-- game, including drawing calls. Layout and protected execution need WoW.
local function noop() end
local function yes() return true end
local function fixed() return 100 end
local combat, raid, grouped = false, false, true
local target = "enemy"
function InCombatLockdown() return combat end
function IsInRaid() return raid end
function IsInGroup() return grouped end
function UnitExists(u)
    return u == "player" or (grouped and (u == "party1" or u == "party2"))
end
function UnitGUID(u) return UnitExists(u) and "guid-" .. u end
function UnitIsUnit(a, b) return a == (b == "target" and target or b) end
function UnitName(u) return u end
function UnitClass() return "Warrior", "WARRIOR" end
function UnitPowerType() return 0 end
UnitCastingInfo, UnitChannelInfo, UnitIsDeadOrGhost = noop, noop, noop
UnitGetTotalAbsorbs, UnitGetIncomingHeals = noop, noop
UnitIsConnected, UnitInRange = yes, yes
UnitLevel, UnitPower, UnitPowerMax, UnitHealth, UnitHealthMax = fixed, fixed, fixed, fixed, fixed
UnitHealthPercent = fixed
CurveConstants = { ScaleTo100 = {} }
function GetPhysicalScreenSize() return 1920, 1080 end
GetTime = fixed
date = os.date
function GetBuildInfo() return "mock" end
InputUtil = {IsGamepadUIEnabled = yes}
C_IncomingSummon = {}
CLASS_ICON_TCOORDS = setmetatable({}, {__index = function() return {0, 1, 0, 1} end})
Enum = {
    CustomAuraButtonDispelTypeTextureStyle = {}, LuaCurveType = {},
    DurationTextBindingProperty = {}, StatusBarInterpolation = {},
}
AnchorUtil = {FlowDirection = {}}
function CreateColor(...) return {...} end
function securecallfunction(f, ...) return f(...) end

local handlers = {}
local Frame = {}
Frame.__index = Frame
for name in ([[
    AddBreakpoint AddDispelTypeTexture AddMaskTexture AddPoint ClearAllPoints
    ClearDurationText EnableMouse RegisterForClicks RegisterUnitEvent SetAllPoints
    SetAlpha SetAlphaFromBoolean SetApplicationCount SetAtlas SetAuraGroupEnabled
    SetAuraGroupFilterString SetAuraGroupLayout SetAuraGroupMaxFrameCount
    SetClipsChildren SetDrawLayer SetEnabled SetFlowLayoutAnchorPoint
    SetFlowLayoutGrowthDirection SetFlowLayoutMaximumLineSize SetFrameLevel
    SetFrameStrata SetHeight SetHitRectInsets SetIcon SetJustifyH SetMinMaxValues
    SetPoint SetScale SetShadowColor SetShadowOffset SetSize SetStatusBarColor
    SetStatusBarTexture SetTexCoord SetTextColor SetTexture SetTextureSliceMargins
    SetTimerDuration SetType SetUnit SetValue SetVertexColor SetWidth SetWordWrap
    UnregisterAllEvents UpdateAllAuras SetDesaturated SetDesaturation RemoveMaskTexture
    SetClampedToScreen SetMovable StartMoving StopMovingOrSizing EnableMouseWheel
]]):gmatch("%S+") do Frame[name] = noop end
local function region()
    return setmetatable({attr = {}, refs = {}, bindings = {}, scripts = {}}, Frame)
end
Frame.CreateTexture, Frame.CreateMaskTexture = region, region
Frame.GetStatusBarTexture = region
function Frame:CreateFontString()
    local fs=region()
    fs.parent=self
    return fs
end
C_StringUtil = {CreateNumericRuleFormatter = region}
C_CurveUtil = {CreateColorCurve = region}
function CreateFrame(_, name, parent)
    local f = region()
    f.parent, f.name = parent, name
    if name then
        assert(not _G[name], "Duplicate frame " .. name)
        _G[name] = f
    end
    return f
end
function Frame:SetFont(path, size)
    assert(path and size > 0 and not path:find("Retired", 1, true))
    self.font = path
    return path ~= "missing.ttf"
end
function Frame:SetText(value) self.text = value end
function Frame:SetFormattedText(fmt, value) self.text = fmt:format(value) end
function Frame:SetShown(value) self.shown = value end
function Frame:Hide() self.shown = false end
function Frame:Show() self.shown = true end
function Frame:SetParent(p) assert(not combat) self.parent = p end
function Frame:GetParent() return self.parent end
function Frame:SetSize(w,h) self.width,self.height=w,h end
function Frame:SetScale(scale) self.scale=scale end
function Frame:SetTexCoord(...) self.uv={...} end
function Frame:GetHeight() return self.height or 1080 end
function Frame:GetEffectiveScale() return 1 end
function Frame:GetFrameLevel() return 2 end
function Frame:GetPoint() return "TOPLEFT", UIParent, "TOPLEFT", 100, -200 end
Frame.GetLeft, Frame.GetTop = fixed, fixed
local timers = 0
function Frame:SetDurationText(timer, options)
    assert(timer and options.textFormat)
    timers = timers + 1
end
function Frame:AddAuraGroup(key, filter, options)
    assert(not combat)
    self.groups = self.groups or {}
    assert(not self.groups[key], "Duplicate aura group "..key)
    self.groups[key] = {filter=filter, candidates=options.candidateFilters, enabled=true,
        max=options.maxFrameCount, layout=options.layout}
    options.initializeFrame(region())
end
function Frame:SetAuraGroupEnabled(key, on) self.groups[key].enabled = on end
function Frame:SetAuraGroupFilterString(key, filter) self.groups[key].filter = filter end
function Frame:SetAuraGroupMaxFrameCount(key, max) self.groups[key].max = max end
function Frame:SetAuraGroupLayout(key, layout) self.groups[key].layout = layout end
function Frame:RegisterEvent(event)
    assert(not handlers[event], "Duplicate event registration " .. event)
    handlers[event] = self
end
function Frame:UnregisterEvent(event) self.unregistered = event end
function Frame:SetScript(name, f) self.scripts[name] = f end
Frame.HookScript = Frame.SetScript
local function fire(event, ...)
    local f = assert(handlers[event], "Unregistered event " .. event)
    f.scripts.OnEvent(f, event, ...)
end

-- The combat test covers crossbar routing. Only run party snippets here.
local function snippet(body)
    local compile = loadstring or load
    return assert(compile("return function(self, owner, down, ...)\n" .. body .. "\nend"))()
end
function Frame:SetAttribute(key, value)
    local changed = self.attr[key] ~= value
    self.attr[key] = value
    if changed and self.scripts.OnAttributeChanged then
        self.scripts.OnAttributeChanged(self, key, value)
    end
end
function Frame:GetAttribute(key) return self.attr[key] end
function Frame:SetFrameRef(key, value) self.refs[key] = value end
function Frame:GetFrameRef(key) return self.refs[key] end
function Frame:RunAttribute(key, ...) return snippet(assert(self.attr[key]))(self, nil, nil, ...) end
function Frame:ClearBindings() self.bindings = {} end
function Frame:SetBindingClick(_, key, name) self.bindings[key] = name end
ClearOverrideBindings = Frame.ClearBindings
function SecureHandlerExecute(frame, body) assert(not combat) snippet(body)(frame) end
function SecureHandlerWrapScript(frame, event, owner, body)
    assert(event == "OnClick")
    frame.press = function() snippet(body)(frame, owner, true) end
end
-- Only the visibility/roster clauses used here. Adjacent [blocks] are
-- alternatives. More complex macro conditions belong in the client.
local function evaluate(driver)
    local matches = {
        group = grouped, ["group:party"] = grouped and not raid, ["group:raid"] = raid,
        combat = combat, nocombat = not combat, ["@raid1,exists"] = raid,
    }
    for i = 1, 4 do
        matches["@party" .. i .. ",exists"] = UnitExists("party" .. i)
    end
    for clause in driver:gmatch("[^;]+") do
        local result = clause:match("(%w+)%s*$")
        if not clause:find("[", 1, true) then return result end
        for cond in clause:gmatch("%[([^%]]+)%]") do
            assert(matches[cond] ~= nil, "Unhandled condition: " .. cond)
            if matches[cond] then return result end
        end
    end
    error("Unmatched state driver " .. driver)
end

function RegisterStateDriver(frame, key, driver)
    assert(not combat)
    if key:sub(1,3) == "xiv" then return end
    if key == "astrafight" then frame:SetAttribute("state-astrafight", "idle") return end
    if key == "visibility" then
        frame.visibility = driver
    else
        local state = evaluate(driver)
        frame:SetAttribute("state-" .. key, tonumber(state) or state)
        frame:RunAttribute("_onstate-" .. key)
    end
end
function UnregisterStateDriver(frame, key) assert(not combat) frame[key] = nil end
function RegisterUnitWatch(frame) assert(not combat) frame.watched = true end
function UnregisterUnitWatch(frame) assert(not combat) frame.watched = false end

UIParent = region()
PartyFrame = CreateFrame("Frame", nil, UIParent)
RaidFrame = CreateFrame("Frame", nil, UIParent)
-- Exercise the entire addon in shipped TOC order so missing module
-- dependencies, login errors and rendering integration failures surface.
for name in ([[
    Clear Cancel RegisterForDrag RemoveMaskTexture SetBlendMode SetColorTexture
    SetCooldown SetCountdownFont SetDrawBling SetDrawEdge SetEdgeTexture SetGradient
    SetHideCountdownNumbers SetOwner SetReverse SetSnapToPixelGrid SetSpacing
    SetSwipeColor SetSwipeTexture SetTexelSnappingBias SetUseCircularEdge
]]):gmatch("%S+") do Frame[name] = noop end
Frame.GetCountdownFontString = region
function Frame:GetAlpha() return self.alpha or 1 end
function Frame:IsShown() return self.shown ~= false end
function Frame:IsVisible()
    if self == AstraPadPartyList and self.visibility then return evaluate(self.visibility) == "show" end
    if self.watched and not UnitExists(self:GetAttribute("unit")) then return false end
    return self:IsShown() and (not self.parent or self.parent:IsVisible())
end
function Frame:GetWidth() return self.width or 1920 end
function Frame:GetText() return self.text end
function Frame:GetStringWidth() return 6 * #tostring(self.text or "") end
function Frame:GetTexture() return nil end
function Frame:GetName() return self.name end
function CreateFont() return region() end
GetBindingKey, GetCursorInfo, hooksecurefunc = noop, noop, noop
function GetBindingAction() return "" end
function GetCVar() return "NONE" end
function HasAction(num) return num and num % 2 == 0 end
function GetActionInfo(n) if HasAction(n) then return "spell", n end end
function GetActionTexture(n) return 1000+n end
function GetGamePadState() return {buttons = {}} end
SetOverrideBindingClick, SetOverrideBinding = Frame.SetBindingClick, Frame.SetBindingClick
C_GamePad = {GetDeviceMappedState = GetGamePadState}
C_Spell = {GetSpellName = function(n) return "Test " .. n end}
C_GamepadUI = {GetFirstGamepadActionStorageSlotIndex = function() return 181 end}
C_Timer = {After = noop, NewTicker = region}
IsShiftKeyDown, IsAltKeyDown, IsControlKeyDown = noop, noop, noop
local conflict = true
C_AddOns = {IsAddOnLoaded = function(k) return conflict and k == "XIVForever" end}
SlashCmdList = {}
local app = {}
local registered, canvas
do
    SettingsPanel = region()
    SettingsPanel:Hide()
    local category = {}
    function SettingsPanel:HookScript() error("Do not hook Blizzard Settings") end
    function HideUIPanel() error("Only the player may dismiss Options") end
    Settings = {}
    function Settings.RegisterVerticalLayoutCategory() error("No native row initializers") end
    function Settings.RegisterCanvasLayoutCategory(panel, name)
        assert(name == "AstraPad" and not panel:IsShown())
        canvas = panel
        return category
    end
    function Settings.RegisterAddOnCategory(c) assert(c==category and not registered) registered=c end
end
for name in io.lines("AstraPad/AstraPad.toc") do
    assert(not name:find("XIVForever_Media", 1, true), "Unexpected media dependency")
    if name:match("%.lua$") then
        assert(loadfile("AstraPad/" .. name))("AstraPad", app)
    end
end
-- Run against an extracted ZIP with only AstraPad present. Check each style,
-- including combinations the simulated controller doesn't display at login.
do
    assert(app.MEDIA == "Interface\\AddOns\\AstraPad\\Media\\")
    local seen, count = {}, 0
    local function asset(path)
        assert(path:sub(1, #app.MEDIA) == app.MEDIA, path)
        if seen[path] then return end
        local file = path:gsub("^Interface\\AddOns\\", ""):gsub("\\", "/")
        file = file .. ".tga"
        local f = assert(io.open(file, "rb"))
        assert(f:read(1), file)
        f:close()
        seen[path], count = true, count + 1
    end
    local v, edit, widgets = app.CrossbarView, app.CrossbarEdit, app.TargetBar
    assert(app.FONT_BODY == "Fonts\\FRIZQT__.TTF" and app.FONT_NUMBER == app.FONT_BODY)
    for _, path in pairs(app.TIMER_FONTS) do assert(path == app.FONT_NUMBER or path == app.FONT_BODY) end
    assert(v.FONT_CAPS == app.FONT_BODY and v.FONT_HELP == app.FONT_BODY and v.FONT_NUMBER == app.FONT_NUMBER)
    assert(app.PartyList.NAME_FONT == app.FONT_BODY and app.PartyList.DIGIT_FONT == app.FONT_NUMBER)
    assert(widgets.NAME_FONT == app.FONT_BODY)
    assert(app.Theme.summary() == "AstraPad" and app.Theme.font() == app.FONT_BODY)
    assert(app.Options.value(app.Options.pages[1][1]) == "AstraPad")
    for _, key in ipairs({"textFont","numberFont","xhbCountFont","xhbRecastFont","xhbLabelFont"}) do
        app.store(key, app.MEDIA .. "Fonts\\Retired.ttf")
        assert(app.fontOverride(key) == nil and app.setting(key):find("Retired", 1, true))
        if key == "textFont" then
            local fs = region()
            app.Appearance.face(fs, app.FONT_BODY, 12)
            assert(fs.font == app.FONT_BODY)
        end
        app.store(key, "Fonts\\ARIALN.TTF")
        assert(app.fontOverride(key) == "Fonts\\ARIALN.TTF")
        app.store(key, nil)
    end
    print("PASS: native font fallback, saved font overrides and missing optional skin")
    for _, path in ipairs({v.SWIPE, v.MASK, v.TEXTURES .. v.CROSS.file, v.TEXTURES .. v.FRAME.file,
        edit.BAND_MASK, edit.TEXTURES .. "ButtonsPS", edit.TEXTURES .. "ButtonsXbox",
        widgets.ATLAS, widgets.STATUS_GLOSS, widgets.CLEANSE, app.JobIcons.ATLAS, app.PartyList.ATLAS}) do
        asset(path)
    end
    for _, path in pairs(v.RECAST) do asset(path) end
    for _, path in pairs(widgets.STATUS_MASK) do asset(path) end
    for _, style in pairs(app.Party.STYLES) do asset(app.MEDIA .. "Textures\\" .. style.file) end
    for _,path in pairs(app.Compass.art) do asset(path) end
    assert(count == 25, count)
    print("PASS: standalone media paths resolve for both skins, the editor, both gamepads and all party states")
end
do
    local j = app.JobIcons
    for _, old in ipairs({"xiv","custom","framed","wow"}) do
        app.store("classIcons",old)
        app.store("classIconMAGE","retired")
        local icon = assert(j.of("MAGE"))
        if old == "wow" then assert(icon.file == j.WOW and not icon.art)
        else assert(icon.file == j.ATLAS and icon.art.file == j.WOW) end
    end
    app.store("classIcons",nil)
    app.store("classIconMAGE",nil)
    assert(not j.of(nil))
    local coords = CLASS_ICON_TCOORDS
    CLASS_ICON_TCOORDS = nil
    assert(not j.of("UNKNOWN"))
    CLASS_ICON_TCOORDS = coords
    print("PASS: old class icon preferences resolve to native class textures with AstraPad frames")
end
assert(app.startupIssue():match("XIV Forever"))
conflict = false
InputUtil.IsGamepadUIEnabled = function() return false end
assert(app.startupIssue():match("Gamepad"))
InputUtil.IsGamepadUIEnabled = yes
assert(not app.startupIssue())
local party, nav, list = app.Party, app.PartyNav, app.PartyList
local function press(key)
    local name = nav.header.bindings[key] or nav.arrows.bindings[key]
    assert(name, "No party binding for " .. key)
    _G[name].press()
end
fire("PLAYER_LOGIN")
fire("PLAYER_ENTERING_WORLD")
assert(not app.Crossbar.lastError, app.Crossbar.lastError)
assert(app.active and app.Crossbar.enabled and app.CrossbarView.root:IsShown())
local command = assert(SlashCmdList.ASTRAPAD)
do
    local secret, saved = {}, issecretvalue
    issecretvalue = function(value) return value == secret end
    fire("ADDON_ACTION_BLOCKED", "OtherAddon", "SetPoint()")
    fire("ADDON_ACTION_FORBIDDEN", secret, "TargetNearestFriend()")
    fire("ADDON_ACTION_FORBIDDEN", "AstraPad", secret)
    assert(not app.Log.blocked and not app.charDB().lastBlocked)
    issecretvalue = saved
    fire("ADDON_ACTION_FORBIDDEN", "AstraPad", "SetPreferredGamepadInteractTarget()")
    for i = 1, 100 do fire("ADDON_ACTION_BLOCKED", "AstraPad", "SetOverrideBindingClick()") end
    assert(app.Log.blocked.count == 101 and app.charDB().lastBlocked == app.Log.blocked)
    local summary = app.Log.blockedSummary()
    assert(summary:find("This session") and summary:find("SetPreferredGamepad") and summary:find("SetOverrideBindingClick"))
    combat = true
    command("errors")
    combat = false
    app.Log.blocked = nil
    assert(app.Log.blockedSummary():find("Earlier session"))
    app.charDB().lastBlocked = nil
    print("PASS: per-character blocked-action reporting filters secrets and distinguishes prior sessions")
end
command("bar 110 0 100")
command("party 90 23 -250")
assert(app.setting("xhbScale") == 110 and app.setting("partyY") == -250)
command("resetlayout")
assert(app.setting("xhbScale") == 100 and app.setting("partyY") == -300)
for _, mode in ipairs({"L","R","WXL","WXR","LR","RL","PICK","none"}) do
    app.Crossbar.header:SetAttribute("xiv-mode",mode)
    app.CrossbarView.refreshSlots()
    assert(not app.Crossbar.lastError, app.Crossbar.lastError)
end
command("edit")
assert(app.CrossbarEdit.active)
command("edit")
assert(not app.CrossbarEdit.active)
print("PASS: TOC startup, conflict checks, crossbar display, editor, commands and layout reset")
assert(list.live and #party.own == 5 and #list.rows == 5)
assert(PartyFrame:GetParent() ~= UIParent and RaidFrame:GetParent() == UIParent)
assert(evaluate(list.holder.visibility) == "show")
assert(evaluate(PartyFrame:GetParent().visibility) == "hide")
raid = true
assert(evaluate(list.holder.visibility) == "hide")
assert(evaluate(PartyFrame:GetParent().visibility) == "show")
raid = false
assert(list.rows[2].name.fs.text == "party1" and list.rows[2].watched)
assert(list.rows[5]:GetAttribute("unit") == "party4")
assert(timers >= 10, "The five rows must each initialize a buff and debuff timer")
assert(not list.rows[1].statuses.groups.hots, "HoT group should be lazy on the default profile")
app.Appearance.refresh()
print("PASS: live party rows, status timers, appearance, party and raid visibility rules")

do
    local oldHealth, oldFormat, oldStyle = UnitHealth, Frame.SetFormattedText, app.setting("style")
    local reads, writes, auras = 0, 0, 0
    local row = list.rows[2]
    local function flush()
        for _, entry in ipairs(list.rows) do
            local body = entry.body
            if body.scripts.OnUpdate then body.scripts.OnUpdate(body) end
            assert(not body.scripts.OnUpdate, "party row kept polling after paint")
        end
    end
    local function healthBurst(body)
        for _, event in ipairs(list.HEALTH_EVENTS) do
            body.scripts.OnEvent(body, event, body.row.unit)
        end
    end
    flush()
    function UnitHealth(unit) reads = reads + 1 return oldHealth(unit) end
    function Frame:SetFormattedText(fmt, value)
        writes = writes + 1
        oldFormat(self, fmt, value)
    end
    for _, entry in ipairs(list.rows) do
        function entry.statuses:UpdateAllAuras() auras = auras + 1 end
    end
    for _, style in ipairs({"modern","xiv"}) do
        app.store("style", style)
        list.restyle()
        reads, writes, auras = 0, 0, 0
        healthBurst(row.body)
        assert(reads == 0 and writes == 0)
        flush()
        assert(reads == 1 and writes == (style == "modern" and 1 or 17) and auras == 0)
    end
    reads, auras = 0, 0
    healthBurst(row.body)
    for i=1,20 do fire("GROUP_ROSTER_UPDATE") end
    healthBurst(list.rows[1].body)
    assert(reads == 0 and auras == 0)
    flush()
    assert(reads == 3 and auras == 3, "one full paint per live row")
    reads, auras = 0, 0
    fire("PLAYER_ENTERING_WORLD")
    flush()
    assert(reads == 3, "entered world with duplicate party repaints")
    reads, auras = 0, 0
    local own = list.rows[1].body
    healthBurst(own)
    for _, mode in ipairs({"raid","solo"}) do
        raid, grouped = mode == "raid", mode == "raid"
        own.scripts.OnHide(own)
        fire("GROUP_ROSTER_UPDATE")
        for i=1,5 do healthBurst(own) end
        flush()
        assert(reads == 0 and auras == 0 and not own.scripts.OnUpdate)
    end
    grouped = true
    own.scripts.OnShow(own)
    assert(reads == 1 and auras == 1, "show must catch up health and auras even without another event")
    local oldGUID, oldName = UnitGUID, UnitName
    function UnitGUID(unit) return unit == "party1" and "new-player" or oldGUID(unit) end
    function UnitName(unit) return unit == "party1" and "NewPlayer" or oldName(unit) end
    fire("GROUP_ROSTER_UPDATE")
    assert(row.name.fs.text == "NewPlayer" and reads == 2 and auras == 2, "visible replacement repaints immediately")
    flush()
    UnitGUID, UnitName = oldGUID, oldName
    fire("GROUP_ROSTER_UPDATE")
    flush()
    UnitHealth, Frame.SetFormattedText = oldHealth, oldFormat
    for _, entry in ipairs(list.rows) do entry.statuses.UpdateAllAuras = nil end
    app.store("style", oldStyle)
    list.restyle()
    print("PASS: coalesced party health and roster updates, no hidden reads, full repaint on show, single world layout")
end

do
    -- Simulate Blizzard running the secure child's refreshUnitChange for
    -- the same occupied group token, including when its person changed.
    local watch = assert(nav.rosterWatch)
    assert(watch.unregistered == "UNIT_NAME_UPDATE" and watch:GetAttribute("unitsPerColumn") == 1)
    local child = CreateFrame("Frame", nil, watch, watch:GetAttribute("template"))
    snippet(watch:GetAttribute("initialConfigFunction"))(child)
    child:SetAttribute("unit", "player")
    press("PADDDOWN")
    press("PADDDOWN")
    child:RunAttribute("refreshUnitChange")
    assert(nav.pick() == "party1", "out of combat checks the actual roster")
    combat = true
    nav.header:SetAttribute("state-astrafight", "fight")
    child:RunAttribute("refreshUnitChange")
    assert(not nav.pick() and not nav.header.bindings.PAD2 and nav.header:GetAttribute("xiv-stale"))
    press("PADDDOWN")
    child:RunAttribute("refreshUnitChange")
    assert(nav.pick() == "player" and not nav.header:GetAttribute("xiv-stale"))
    press("PAD2")
    press("PADDDOWN")
    press("PADDDOWN")
    local exists, say, helpful = UnitExists, app.say, IsSpellHelpful
    local messages = 0
    function UnitExists(unit) return unit ~= "party1" and exists(unit) end
    function app.say(text)
        assert(text:find("Party selection expired"))
        messages = messages + 1
    end
    IsSpellHelpful = yes
    AstraPadNavConfirm.press()
    assert(not nav.pick() and nav.header:GetAttribute("xiv-stale") and messages == 0)
    assert(nav.header:RunAttribute("xiv-route", "spell", 100) == false)
    assert(messages == 1 and not nav.header:GetAttribute("xiv-stale"))
    assert(nav.header:RunAttribute("xiv-route", "spell", 100) == nil)
    press("PADDDOWN")
    assert(nav.header:RunAttribute("xiv-route", "spell", 100) == "player")
    press("PAD2")
    assert(messages == 1)
    UnitExists, app.say, IsSpellHelpful = exists, say, helpful
    combat = false
    nav.header:SetAttribute("state-astrafight", "idle")
    print("PASS: secure group refresh invalidates teammate picks in combat and preserves player selection")
end

local marks = party.marks[party.own[2].frame]
press("PADDDOWN")
press("PADDDOWN")
assert(nav.pick() == "party1" and marks.soft.shown and not marks.hard.shown)
target = "party1"
fire("PLAYER_TARGET_CHANGED")
assert(marks.both.shown and not marks.soft.shown)
press("PAD2")
assert(marks.hard.shown and not marks.both.shown and not nav.pick())
target = "enemy"
fire("PLAYER_TARGET_CHANGED")
assert(not marks.hard.shown and not marks.soft.shown and not marks.both.shown)
print("PASS: soft, combined and hard target highlights, cancel and clear")
do
    local tile = list.rows[1].tile
    local player = party.marks[tile]
    local style, tint = app.setting("style"), app.setting("softColor")
    local white, accent = {1,1,1}, {app.Theme.accent("party")}
    local colors = {gold = {soft = {1,.79,.18}, hard = accent},
        white = {soft = white, hard = accent}, accent = {soft = accent, hard = white}}
    for _, mark in pairs(player) do
        function mark:SetFrameLevel(value) assert(not combat) self.level = value end
        function mark:GetFrameLevel() return self.level or (tile:GetFrameLevel() - 1) end
        for _, edge in ipairs(mark.outline) do
            function edge:SetColorTexture(...) self.color = {...} end
        end
    end
    local function check(wanted)
        local ink = colors[app.setting("softColor")]
        for kind, mark in pairs(player) do
            assert(mark:IsShown() == (kind == wanted))
            assert(mark.plate:IsShown() == not list.flat)
            assert(#mark.outline == (kind == "both" and 5 or 4))
            assert(mark:GetParent() == tile and tile:GetParent() == list.rows[1], "range fade must not dim the selection")
            if kind ~= "hard" then
                assert(#mark.keyline == #mark.outline)
                for _, edge in ipairs(mark.keyline) do
                    assert(edge:IsShown() == list.flat, "contrast stroke leaked across themes")
                end
            end
            if list.flat then
                assert(mark:GetFrameLevel() > tile:GetFrameLevel() + 8, "outline buried under compact gauges")
            else
                assert(mark:GetFrameLevel() < tile:GetFrameLevel(), "Starlight plate obscures health")
            end
            for i,edge in ipairs(mark.outline) do
                assert(edge:IsShown() == list.flat)
                if list.flat then
                    local c = edge.color
                    local expected = (kind == "hard" or i == 5) and ink.hard or ink.soft
                    assert(c[1] == expected[1] and c[2] == expected[2] and c[3] == expected[3] and c[4] == 1)
                end
            end
        end
    end
    for _, preview in ipairs({false, true}) do
        grouped = not preview
        assert(list.preview(preview))
        for _, look in ipairs({"xiv", "modern"}) do
            app.store("style", look)
            for _, color in ipairs({"gold", "white", "accent"}) do
                app.store("softColor", color)
                list.restyle()
                combat = not preview
                press("PADDDOWN")
                assert(nav.pick() == "player" and not marks.soft.shown)
                check("soft")
                target = "player"
                fire("PLAYER_TARGET_CHANGED")
                check("both")
                press("PAD2")
                check("hard")
                target = "enemy"
                fire("PLAYER_TARGET_CHANGED")
                check(nil)
                combat = false
            end
        end
    end
    assert(list.preview(false))
    grouped = true
    app.store("style", style)
    app.store("softColor", tint)
    list.restyle()
    for _, mark in pairs(player) do
        mark.GetFrameLevel,mark.SetFrameLevel,mark.level = nil,nil,nil
        for _, edge in ipairs(mark.outline) do edge.SetColorTexture,edge.color = nil,nil end
    end
    print("PASS: live combat and preview player outlines, compact layers, tints and Starlight plates")
end

-- Capture the strokes as they are built. At zero row gap even the backing
-- must fit inside the two horizontal and three vertical units of padding.
do
    local tile = CreateFrame("Frame")
    party.prepare(tile)
    local selection = party.marks[tile]
    local created = 0
    for _, mark in pairs(selection) do
        function mark:CreateTexture(_, layer)
            created = created + 1
            local edge = region()
            edge.layer, edge.points = layer, {}
            function edge:SetPoint(anchor, parent, relative, x, y)
                assert(parent == tile and anchor == relative)
                self.points[anchor] = {x, y}
            end
            function edge:SetWidth(w) self.width = w end
            function edge:SetHeight(h) self.height = h end
            function edge:SetColorTexture(...) self.color = {...} end
            return edge
        end
    end
    party.restyle(tile, true)
    local count = created
    local function verify(edge, layer, width, x, y)
        assert(edge.layer == layer and (edge.width or edge.height) == width)
        local n = 0
        for anchor, point in pairs(edge.points) do
            n = n + 1
            local dx = anchor:find("LEFT") and -x or x
            local dy = anchor:find("TOP") and y or -y
            assert(point[1] == dx and point[2] == dy, "incorrect selection inset")
        end
        assert(n == 2)
    end
    for kind, mark in pairs(selection) do
        local hard = kind == "hard"
        for i, edge in ipairs(mark.outline) do
            local stripe = i == 5
            local y = (hard or i > 2) and 0 or 3
            verify(edge, "OVERLAY", hard and 1 or 3, hard and 0 or stripe and -2 or 2, stripe and -2 or y)
            if not hard then
                local backing = mark.keyline[i]
                verify(backing, "ARTWORK", stripe and 5 or 4, stripe and -1 or 2, stripe and -1 or y)
                local c = backing.color
                assert(math.max(c[1], c[2], c[3]) < .1 and c[4] == 1, "keyline must remain dark over gold HP")
            end
        end
    end
    party.restyle(tile, false)
    party.restyle(tile, true)
    assert(created == count, "restyling recreated the selection")
    party.marks[tile] = nil
    print("PASS: soft and combined outlines keep a dark inner edge, inset hard stripe and zero-gap spacing")
end

grouped = false
assert(evaluate(list.holder.visibility) == "hide")
fire("GROUP_ROSTER_UPDATE")
list.toggleTest()
assert(list.testing and #party.samples == 5 and not party.own)
assert(evaluate(list.holder.visibility) == "show")
assert(PartyFrame:GetParent() == UIParent)
press("PADDUP")
assert(not nav.rangeUnit(), "A preview cannot redirect range checks")
press("PADDUP")
assert(nav.pickSample() == 5 and not nav.pick())
assert(nav.describe()[1]:find("preview"))
assert(party.marks[party.samples[5].frame].soft.shown)
list.toggleTest()
assert(list.live and not list.testing and not party.samples)
assert(list.rows[5].watched and not list.holder.scripts.OnUpdate)
assert(nav.describe()[1]:find("solo"))
press("PADDUP")
press("PADDDOWN")
assert(not nav.pickSample() and not nav.pick() and not nav.header.bindings.PAD2)
command("status")
print("PASS: closing preview keeps both solo directions reserved without a selection")
list.toggleTest()
combat = true
assert(evaluate(list.holder.visibility) == "hide")
fire("PLAYER_REGEN_DISABLED")
assert(list.testPending)
combat = false
fire("PLAYER_REGEN_ENABLED")
assert(list.live and not list.testing and not nav.pickSample())
list.toggleTest()
grouped = true
assert(evaluate(list.holder.visibility) == "hide")
fire("GROUP_ROSTER_UPDATE")
assert(list.live and not list.testing and #party.own == 5)
assert(list.rows[2].name.fs.text == "party1")
print("PASS: preview, D-pad wrap, exit, combat deferral and restoring real teammates")

-- Full addon login and actual options frames. Leave controller combat tests
-- to combat.lua, which runs the combat state drivers and click bindings.
local opt, ui, view = app.Options, app.OptionsView, app.CrossbarView
local function hit(btn) assert(btn.scripts.OnClick)(btn,"LeftButton",false) end
local function rowIndex(tab,key)
    for i, row in ipairs(opt.pages[tab]) do if row.key==key then return i end end
    error("Unknown option "..key)
end
do
    local guide, h = app.Guide, app.Crossbar.header
    local previous, mapped = C_CVar, C_GamePad.GetDeviceMappedState
    local index, layer = h:GetAttribute("xiv-l1-index"), h:GetAttribute("xiv-layer-on")
    local value, writes, removes = "1", 0, 0
    local key = "GamepadShowPersistentInputLegend"
    assert(guide.fallback and guide.frame:IsShown() and not guide.owned)
    C_CVar = {
        GetCVar=function(name) return name == key and value or "NONE" end,
        SetTempCVar=function(name,setting)
            assert(name==key and setting=="0" and not combat)
            value, writes = setting, writes+1
        end,
        RemoveTempCVar=function(name)
            assert(name==key and not combat)
            value, removes = "1", removes+1
        end,
    }
    guide.refresh()
    assert(guide.owned and not guide.fallback and writes==1 and value=="0")
    assert(guide.mode=="party" and guide.cells[1].title.text=="Soft target")
    local confirm = opt.pages[3][rowIndex(3,"navConfirm")]
    assert(not app.setting("navConfirm"))
    press("PADDDOWN")
    guide.update()
    assert(guide.selected and guide.cells[7].keys.text==guide.keys.lb.."+"..guide.keys.right)
    opt.setValue(confirm,true)
    guide.update()
    assert(guide.cells[7].keys.text==guide.keys.a and guide.cells[8].title.text=="Clear")
    press("PAD2")
    opt.setValue(confirm,false)
    h:SetAttribute("xiv-l1-index",4)
    C_GamePad.GetDeviceMappedState=function() return {buttons={[4]=true}} end
    guide.update()
    assert(guide.mode=="friendly" and guide.cells[3].title.text:find("Release"))
    press("PADDDOWN")
    guide.update()
    assert(guide.cells[3].title.text=="Confirm soft target")
    press("PAD2")
    grouped=false
    guide.update()
    assert(guide.mode=="nativeFriendly" and guide.cells[1].title.text=="Target yourself")
    grouped=true
    C_GamePad.GetDeviceMappedState=mapped
    h:SetAttribute("xiv-l1-index",index)
    h:SetAttribute("xiv-mode","PICK")
    guide.update()
    assert(guide.mode=="sets" and guide.cells[8].title.text=="Set 8")
    h:SetAttribute("xiv-layer-on",1)
    guide.update()
    assert(guide.mode=="shortcuts" and guide.cells[2].title.text=="Quest map")
    assert(guide.cells[8].keys.text=="Right stick" and guide.cells[8].title.text=="Tilt to zoom")
    h:SetAttribute("xiv-layer-on",layer)
    h:SetAttribute("xiv-mode","L")
    guide.update()
    app.SpellWheel = {owner={}}
    guide.update()
    assert(guide.mode=="spellWheel" and guide.cells[3].title.text=="Cast selection")
    assert(guide.cells[5].title.text=="Cycle spells" and guide.cells[7].title.text=="Cancel")
    assert(not guide.cells[8].keys:IsShown())
    app.SpellWheel.owner = nil
    guide.update()
    app.SpellWheel = {owner={},axes=true}
    guide.update()
    assert(guide.cells[3].keys.text=="Release stick" and guide.cells[8].title.text=="Confirm")
    app.SpellWheel = nil
    guide.update()
    assert(guide.mode=="trigger" and guide.cells[8].title.text=="Edit slots")
    app.store("xhbLock",true)
    guide.refresh()
    assert(not guide.cells[8].keys:IsShown())
    app.store("xhbLock",false)
    combat=true
    guide.update()
    assert(not guide.cells[8].keys:IsShown())
    combat=false
    h:SetAttribute("xiv-mode","RL")
    guide.update()
    assert(guide.mode=="extra" and guide.cells[8].keys:IsShown())
    h:SetAttribute("xiv-mode","none")
    grouped=false
    guide.update()
    assert(guide.mode=="solo" and guide.cells[1].title.text=="Enemies")
    list.toggleTest()
    guide.update()
    assert(guide.mode=="preview")
    combat=true
    guide.update()
    assert(guide.mode=="solo")
    combat=false
    grouped=true
    fire("GROUP_ROSTER_UPDATE")
    assert(not list.testing)
    opt.open=true
    guide.update()
    assert(not guide.frame:IsShown())
    opt.open=false
    guide.update()
    assert(guide.frame:IsShown())
    local book, ready = app.Binds.observedBook, app.CrossbarEdit.bookReady
    app.Binds.observedBook, app.CrossbarEdit.bookReady = true, yes
    guide.update()
    assert(guide.mode=="book" and guide.cells[1].keys.text==guide.keys.x)
    app.Binds.observedBook, app.CrossbarEdit.bookReady = book, ready
    guide.update()
    assert(guide.mode=="party")
    print("PASS: guide tracks party picks, optional A, shoulders, slots, combat, solo, spellbook and menus")
    local mode=opt.pages[4][rowIndex(4,"guideMode")]
    opt.setValue(mode,"off")
    assert(not guide.frame:IsShown() and value=="0" and writes==1)
    command("guide wow")
    assert(not guide.frame:IsShown() and value=="1" and removes==1 and not guide.owned)
    value="0"
    command("guide on")
    assert(guide.frame:IsShown() and not guide.owned and writes==1)
    command("guide")
    assert(not guide.frame:IsShown() and value=="0")
    command("guide wow")
    assert(value=="0" and removes==1)
    value="1"
    command("guide on")
    combat=true
    app.store("guideMode","native")
    guide.refresh()
    assert(guide.pending and removes==1)
    combat=false
    fire("PLAYER_REGEN_ENABLED")
    assert(not guide.pending and not guide.owned and removes==2 and value=="1")
    C_CVar=previous
    command("guide on")
    assert(guide.frame:IsShown() and guide.fallback and not guide.owned)
    print("PASS: guide options, slash toggle, combat deferral, native restoration and pre-disabled legends")
end
do
    local originalRoles, originalExists = UnitGroupRolesAssigned, UnitExists
    local assigned = {player="DAMAGER", party1="HEALER", party2="TANK", party3="DAMAGER", party4="NONE"}
    function UnitExists(u) return originalExists(u) or (grouped and (u=="party3" or u=="party4")) end
    function UnitGroupRolesAssigned(u) return assigned[u] end
    local option = opt.pages[3][rowIndex(3,"partyOrder")]
    local function expectOrder(...)
        local expected = {...}
        for i, index in ipairs(expected) do
            local row = list.rows[index]
            assert(list.order[i] == index and row.indexText.text == i)
            assert(nav.header:GetAttribute("xiv-order-"..i) == index)
            assert(nav.header:GetAttribute("xiv-position-"..index) == i)
            if not list.testing then assert(row:GetAttribute("unit")==list.UNITS[index]) end
            if i>1 then assert(row.sortedY < list.rows[expected[i-1]].sortedY) end
        end
    end
    for _, row in ipairs(list.rows) do
        function row:SetPoint(_, _, _, _, y)
            assert(not combat, "Moved secure row in combat")
            self.sortedY = y
        end
    end
    fire("GROUP_ROSTER_UPDATE")
    list.layout()
    expectOrder(1,2,3,4,5)
    opt.setValue(option, "roles")
    expectOrder(3,2,1,4,5)
    for _, i in ipairs({3,2,1,4,5,3}) do
        press("PADDDOWN")
        local member = list.UNITS[i]
        assert(nav.pick()==member and nav.rangeUnit()==member)
        assert(party.marks[list.rows[i].tile].soft:IsShown() and target=="enemy")
    end
    opt.setValue(option, "self")
    expectOrder(1,3,2,4,5)
    assert(nav.pick()=="party2", "Changing order transferred the soft pick")
    press("PADDUP")
    assert(nav.pick()=="player" and party.marks[list.rows[1].tile].soft:IsShown())
    press("PAD2")
    press("PADDDOWN")
    assert(nav.pick()=="player")
    press("PADDDOWN")
    assert(nav.pick()=="party2")
    combat = true
    assigned.party1, assigned.party2 = "TANK", "HEALER"
    fire("PLAYER_ROLES_ASSIGNED")
    fire("GROUP_ROSTER_UPDATE")
    expectOrder(1,3,2,4,5)
    assert(list.layoutPending and nav.pick()=="party2")
    combat = false
    fire("PLAYER_REGEN_ENABLED")
    expectOrder(1,2,3,4,5)
    assert(nav.pick()=="party2" and not list.layoutPending)
    press("PADDUP")
    assert(nav.pick()=="party1")
    press("PAD2")
    assigned.party4 = "TANK"
    fire("PLAYER_ROLES_ASSIGNED")
    expectOrder(1,2,5,3,4)
    UnitGroupRolesAssigned = nil
    fire("GROUP_ROSTER_UPDATE")
    expectOrder(1,2,3,4,5)
    print("PASS: live role order, stable ties, unassigned fallback, persistent picks and deferred role changes")

    grouped = false
    fire("GROUP_ROSTER_UPDATE")
    UnitGroupRolesAssigned = function(u) if u=="player" then return "DAMAGER" end end
    command("test")
    opt.setValue(option, "roles")
    expectOrder(2,3,1,4,5)
    press("PADDDOWN")
    assert(nav.pickSample()==2 and not nav.rangeUnit() and party.marks[list.rows[2].tile].soft:IsShown())
    press("PADDDOWN")
    assert(nav.pickSample()==3)
    press("PADDDOWN")
    assert(nav.pick()=="player" and not nav.rangeUnit() and party.marks[list.rows[1].tile].soft:IsShown())
    press("PAD2")
    opt.adjustRow(option,0)
    expectOrder(1,2,3,4,5)
    grouped = true
    UnitGroupRolesAssigned, UnitExists = originalRoles, originalExists
    fire("GROUP_ROSTER_UPDATE")
    for _,row in ipairs(list.rows) do row.SetPoint, row.sortedY = nil, nil end
    assert(not app.db().partyOrder and not nav.pick() and not nav.pickSample())
    print("PASS: sample rows sort and select by role, preserve self and cannot redirect casts")
end
assert(app.Theme.modern() and view.geo.modern and list.flat)
do
    local oldInfo, oldAPI, oldHelpful, oldItem = GetActionInfo, C_ActionBar, IsSpellHelpful, IsHelpfulItem
    local oldSecret, secret = issecretvalue, {}
    local slot = view.groups.mainL.slots[1]
    local action, vertex = slot.action, slot.icon.SetVertexColor
    local kind, id, range = "spell", 99901, false
    local checked, red, checks = nil, false, 0
    function GetActionInfo(n)
        if n == action then return kind, id, "spell" end
        return oldInfo(n)
    end
    function IsSpellHelpful(spell)
        if spell == id then checks = checks+1 end
        return spell == 99901
    end
    function IsHelpfulItem(item) return item == 99902 end
    issecretvalue = function(value) return value == secret end
    C_ActionBar = { IsActionInRange = function(n, unit)
        if n == action then
            checked = unit or "target"
            if unit == "party1" then return range end
        end
        return true
    end }
    function slot.icon:SetVertexColor(r,g,b)
        local tint = view.TINT_RANGE
        red = r == tint[1] and g == tint[2] and b == tint[3]
    end
    view.refreshSlots()
    assert(checked == "target" and not red and checks == 0)
    press("PADDDOWN")
    assert(checked == "player" and not red)
    press("PADDDOWN")
    assert(checked == "party1" and red and target == "enemy")
    range = true
    view.updateTints()
    assert(not red and checks == 1, "Tint updates must reuse the action classification")
    range = 0
    view.updateTints()
    assert(red)
    range = secret
    view.updateTints()
    assert(not red and checked == "party1")
    range = nil
    view.updateTints()
    assert(not red)
    range, id = false, 99903
    view.refreshSlots()
    assert(checked == "target" and not red, "Offensive spell kept a cached friendly target")
    kind, id = "macro", 99901
    view.refreshSlots()
    assert(checked == "target" and not red)
    kind, id = "item", 99902
    view.refreshSlots()
    assert(checked == "party1" and red)
    press("PAD2")
    assert(checked == "target" and not red and not nav.pick() and target == "enemy")
    GetActionInfo, C_ActionBar, IsSpellHelpful, IsHelpfulItem = oldInfo, oldAPI, oldHelpful, oldItem
    issecretvalue, slot.icon.SetVertexColor = oldSecret, vertex
    view.refreshSlots()
    print("PASS: helpful spell and item range follows the real selection, attacks and macros keep normal targeting")
end
do
    local draw, calls = app.Compass.draw, 0
    app.Compass.draw = function(...) calls = calls+1 return draw(...) end
    command("hotbar")
    calls = 0
    hit(ui.rows[1])
    assert(calls == 1 and not app.Theme.modern())
    hit(ui.rows[1].plus)
    assert(calls == 2 and app.Theme.modern())
    opt.select(rowIndex(1,"buttonHints"))
    calls = 0
    opt.input("right")
    assert(calls == 1)
    opt.input("default")
    assert(calls == 2)
    app.Theme.refresh()
    assert(calls == 3, "External style changes must still update the menu")
    opt.close()
    app.Compass.draw = draw
    print("PASS: one compass draw per style click and controller label change")
end
command("")
assert(opt.open and ui.menu:IsShown() and ui.rows[1].value.text=="AstraPad")
hit(ui.rows[1])
assert(not app.Theme.modern() and not view.geo.modern and not list.flat and app.Theme.summary() == "Starlight")
hit(ui.rows[1].plus)
assert(app.Theme.modern() and view.geo.modern and list.flat)
hit(ui.tabs[2])
assert(opt.page==2 and ui.rows[1].value.text=="Set 2  /  Left")
for _, key in ipairs({"xhbWXL","xhbWXR","xhbLRBar","xhbRLBar"}) do
    local i=rowIndex(2,key)
    local original=app.setting(key)
    opt.select(i)
    hit(ui.rows[i].plus)
    assert(app.setting(key)~=original)
    assert(ui.rows[i].value.text==opt.value(opt.row()))
    hit(ui.rows[i].minus)
    assert(app.setting(key)==original)
end
for tab=1,3 do
    opt.tab(tab)
    for i, row in ipairs(opt.pages[tab]) do
        opt.select(i)
        opt.input("right")
        opt.input("default")
        assert(app.setting(row.key)==app.DEFAULTS[row.key],row.key)
        assert(not app.Crossbar.lastError,app.Crossbar.lastError)
    end
end
opt.input("cancel")
assert(not opt.open and not ui.menu:IsShown() and not list.testing)
print("PASS: all menu tabs, live appearance switch, independent routes, per-row reset and close")

do
    command("hotbar")
    local function cursor(page, index)
        assert(opt.page==page and opt.index==index)
        local entries=opt.pages[page]
        local count=0
        for i,b in ipairs(ui.tabs) do assert(b.active==(i==page)) end
        for i,row in ipairs(ui.rows) do
            if row:IsShown() then
                count=count+1
                assert(i>=ui.first and i<ui.first+7)
                assert(row.name.text==opt.label(entries[i]))
                assert(row.value.text==opt.value(entries[i]))
                assert(row.marker:IsShown()==(index==i) and row.glow:IsShown()==(index==i))
                local changing = index==i and entries[i].key~=nil
                assert(row.plus:IsShown()==changing and row.minus:IsShown()==changing)
            end
        end
        assert(ui.rows[index]:IsShown() and count==math.min(#entries,7))
        assert(ui.up:IsShown()==(ui.first>1))
        assert(ui.down:IsShown()==(ui.first+6<#entries))
    end
    for page,entries in ipairs(opt.pages) do
        hit(ui.tabs[page])
        local uv=ui.light.uv
        assert(#uv==8)
        -- The active wedge is centered at noon in the light texture.
        -- Its inverse rotation must land there from each compass stop.
        local angle=(page-1)*math.pi*2/5
        local x,y=.5+.3*math.sin(angle),.5-.3*math.cos(angle)
        local function sample(k)
            return uv[k]+x*(uv[k+4]-uv[k])+y*(uv[k+2]-uv[k])
        end
        assert(math.abs(sample(1)-.5)<.00001 and math.abs(sample(2)-.2)<.00001)
        for i=1,#entries do cursor(page,i) opt.input("down") end
        cursor(page,1)
        opt.input("up")
        cursor(page,#entries)
        hit(ui.foot.right)
        cursor(page%5+1,1)
    end
    print("PASS: all five compass wedges, seven-row scrolling, page reset, labels and cursor wrap")
    assert(app.DEFAULTS.xhbHelp==nil)
    for _,row in ipairs(opt.pages[1]) do assert(row.key~="xhbHelp") end
    local show=app.setting("xhbShowTop")
    hit(ui.down)
    cursor(1,8)
    assert(opt.row().key=="xhbShowTop")
    assert(show==app.setting("xhbShowTop"))
    hit(ui.foot.accept)
    assert(show~=app.setting("xhbShowTop"))
    hit(ui.rows[8].minus)
    assert(show==app.setting("xhbShowTop"))
    ui.rows[8].scripts.OnMouseWheel(ui.rows[8],-1)
    cursor(1,9)
    hit(ui.up)
    cursor(1,2)
    hit(ui.up)
    cursor(1,1)
    ui.menu.scripts.OnMouseWheel(ui.menu,1)
    cursor(1,#opt.pages[1])
    assert(opt.row().key=="xhbClassWheels" and app.setting("xhbClassWheels"))
    hit(ui.foot.accept)
    assert(not app.setting("xhbClassWheels"))
    hit(ui.foot.accept)
    assert(app.setting("xhbClassWheels"))
    print("PASS: click and wheel navigation, hidden Hotbar settings, footer select and adjustments")
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    local f=ui.menu
    local function fit(percent)
        local width,height=UIParent:GetWidth(),UIParent:GetHeight()
        local sw,sh=f:GetWidth()*f.scale,f:GetHeight()*f.scale
        local ratio=math.max(sw/width,sh/height)
        assert(math.abs(100*ratio-percent)<.01)
        assert(sw<=width+.01 and sh<=height+.01)
    end
    for _,size in ipairs({{1280,720},{1024,768},{3840,2160},{3440,1440}}) do
        UIParent:SetSize(unpack(size))
        fire("DISPLAY_SIZE_CHANGED")
        fit(65)
        cursor(1,#opt.pages[1])
    end
    UIParent:SetSize(w,h)
    fire("UI_SCALE_CHANGED")
    fit(65)
    local partyScale,barScale=app.setting("partyScale"),app.setting("xhbScale")
    hit(ui.tabs[4])
    local index = rowIndex(4,"menuScale")
    opt.select(index)
    opt.input("left")
    fit(60)
    cursor(4,index)
    assert(app.db().menuScale==60)
    opt.adjustRow(opt.row(),-10)
    fit(50)
    hit(ui.foot.back)
    command("layout")
    fit(50)
    opt.select(index)
    opt.adjustRow(opt.row(),15)
    fit(100)
    opt.input("default")
    fit(65)
    assert(app.db().menuScale==nil and app.setting("partyScale")==partyScale and app.setting("xhbScale")==barScale)
    print("PASS: live menu size, lower and upper limits, reopening, restoration and independent frame sizes")
    hit(ui.foot.back)
    assert(not opt.open and not app.Binds.claims["xhb-options"])
    print("PASS: 4:3, 720p, 4K and ultrawide scaling, selection retention and clickable close")
end

do
    local row = list.rows[2]
    local function choose(page, key, value)
        opt.setValue(opt.pages[page][rowIndex(page,key)], value)
        assert(app.setting(key)==value)
    end
    local function color(region,r,g,b)
        local c=assert(region.color)
        assert(c[1]==r and c[2]==g and c[3]==b)
    end
    local function remember(self,...) self.color={...} end
    local function desaturation(self,on) self.desat=on end
    local original=RAID_CLASS_COLORS
    RAID_CLASS_COLORS={WARRIOR={r=.8,g=.62,b=.42}}
    local hp=row.original.hp
    hp.fill.SetStatusBarColor,hp.foot.SetStatusBarColor=remember,remember
    for _,mark in pairs(marks) do
        mark.plate.SetVertexColor,mark.plate.SetDesaturated=remember,desaturation
    end
    press("PADDDOWN")
    press("PADDDOWN")
    choose(1,"style","xiv")
    assert(marks.soft.shown and marks.soft.plate:IsShown())
    local _,_,class=app.Appearance.classTints("WARRIOR")
    color(hp.fill,unpack(class))
    choose(3,"partyFill","accent")
    local r,g,b=app.Theme.accent("party")
    color(hp.fill,r,g,b)
    color(hp.foot,r*list.FOOT,g*list.FOOT,b*list.FOOT)
    choose(3,"partyFill","dark")
    color(hp.fill,.45,.51,.6)
    choose(3,"partyFill","class")
    color(hp.fill,unpack(class))
    choose(3,"softColor","accent")
    for _,mark in ipairs({marks.soft,marks.both}) do
        assert(mark.plate.desat)
        color(mark.plate,r,g,b)
    end
    choose(3,"softColor","white")
    assert(marks.soft.plate.desat and not marks.hard.plate.desat)
    color(marks.soft.plate,1,1,1)
    choose(3,"softColor","gold")
    assert(not marks.soft.plate.desat and not marks.both.plate.desat)
    color(marks.soft.plate,1,1,1)
    assert(nav.pick()=="party1")
    press("PAD2")
    hp.fill.SetStatusBarColor,hp.foot.SetStatusBarColor=nil,nil
    for _,mark in pairs(marks) do mark.plate.SetVertexColor,mark.plate.SetDesaturated=nil,nil end
    RAID_CLASS_COLORS=original
    print("PASS: Starlight class, accent and dark HP bars, soft and combined plate colors, persistent pick")

    local directions=AnchorUtil.FlowDirection
    AnchorUtil.FlowDirection={Left="left",Right="right",Down="down"}
    local auras,shelf,slot=row.statuses,row.shelf,row.buffSlots[2]
    local function point(self,anchor,_,_,dx) self.anchor,self.dx=anchor,dx end
    shelf.SetPoint,slot.SetPoint=point,point
    function auras:SetFlowLayoutGrowthDirection(horizontal) self.direction=horizontal end
    function auras:SetFlowLayoutAnchorPoint(anchor) self.anchor=anchor end
    for _,style in ipairs({"xiv","modern"}) do
        choose(1,"style",style)
        for _,filter in ipairs({"none","buffs","debuffs","all"}) do
            choose(3,"partyStatuses",filter)
            for _,scale in ipairs({60,100,180}) do
                choose(4,"partyScale",scale)
                command("layout")
                opt.select(3)
                opt.input("accept")
                opt.drag(4000,-250)
                assert(list.statusLeft == (filter ~= "none"), style.." "..filter.." "..scale)
                opt.input("cancel")
                opt.input("cancel")
                assert(not list.statusLeft)
            end
        end
        choose(4,"partyScale",100)
        command("layout")
        opt.select(3)
        opt.input("accept")
        assert(opt.moving=="party")
        opt.drag(4000,-250)
        assert(app.setting("partyX")==app.Layout.width()-list.holder:GetWidth())
        assert(shelf.anchor=="TOPRIGHT" and shelf.dx<0 and auras.anchor==shelf.anchor and auras.direction=="left")
        opt.drag(10,-250)
        assert(shelf.anchor=="TOPLEFT" and shelf.dx>0 and auras.anchor==shelf.anchor and auras.direction=="right")
        opt.input("cancel")
        opt.input("cancel")
    end
    grouped=false
    fire("GROUP_ROSTER_UPDATE")
    command("layout")
    assert(list.testing and opt.ownsPreview)
    opt.select(3)
    opt.input("accept")
    opt.zoom(16)
    opt.drag(4000,-250)
    assert(slot.anchor=="TOPRIGHT" and slot.dx<0)
    opt.input("cancel")
    assert(slot.anchor=="TOPLEFT" and slot.dx>0)
    grouped=true
    fire("GROUP_ROSTER_UPDATE")
    opt.input("cancel")
    AnchorUtil.FlowDirection=directions
    shelf.SetPoint,slot.SetPoint=nil,nil
    auras.SetFlowLayoutGrowthDirection,auras.SetFlowLayoutAnchorPoint=nil,nil
    print("PASS: both party skins mirror live and sample statuses at the right edge, including mover and undo")
end

do
    local function choose(key, value)
        opt.setValue(opt.pages[3][rowIndex(3,key)],value)
        assert(app.setting(key)==value)
    end
    local groups = list.rows[1].statuses.groups
    assert(groups.buffs.filter=="HELPFUL|PLAYER" and groups.debuffs.filter=="HARMFUL")
    assert(groups.buffs.enabled and groups.debuffs.enabled and not groups.hots.enabled)
    choose("partyDispellable",true)
    choose("partyBuffFilter","hots")
    for _,row in ipairs(list.rows) do
        local g = row.statuses.groups
        assert(g.debuffs.enabled and g.debuffs.filter=="HARMFUL|RAID_PLAYER_DISPELLABLE")
        assert(g.hots.enabled and not g.buffs.enabled and g.hots.filter=="HELPFUL|PLAYER")
        assert(g.hots.max==app.setting("partyStatusMax") and g.hots.layout.layoutIndex>g.debuffs.layout.layoutIndex)
        local ids = g.hots.candidates.includeSpellIDs
        for _,id in ipairs({139,10929,425268,425277,774,25299,8936,9858,408120,1238215,408124,408521,1239243}) do
            assert(ids[id], "Missing HoT rank "..id)
        end
        assert(not ids[17] and not ids[1240849] and not ids[1243], "Shields, bounces and general buffs are not HoTs")
    end
    local hots = groups.hots
    choose("partyStatuses","none")
    assert(not hots.enabled and not groups.buffs.enabled and not groups.debuffs.enabled)
    choose("partyStatuses","debuffs")
    assert(not hots.enabled and groups.debuffs.enabled)
    choose("partyStatuses","buffs")
    assert(hots.enabled and not groups.buffs.enabled and not groups.debuffs.enabled)
    choose("partyBuffFilter","all")
    assert(not hots.enabled and groups.buffs.enabled and groups.buffs.filter=="HELPFUL" and not groups.buffs.candidates)
    choose("partyStatuses","all")
    choose("partyBuffFilter","hots")
    assert(hots==groups.hots and hots.enabled and groups.debuffs.enabled)
    combat=true
    opt.setValue(opt.pages[3][rowIndex(3,"partyBuffFilter")],"mine")
    assert(hots.enabled and app.setting("partyBuffFilter")=="hots")
    combat=false
    print("PASS: independent native dispel and player HoT filters, rank coverage, icon limits, reuse and combat lock")

    grouped=false
    fire("GROUP_ROSTER_UPDATE")
    list.toggleTest()
    local sample = list.rows[2]
    local function phase(n)
        list.started = GetTime()-n*list.STATE_TIME
        list.holder.scripts.OnUpdate()
    end
    phase(7)
    local slots = sample.buffSlots
    assert(slots[1]:IsShown() and not slots[2]:IsShown() and not slots[3]:IsShown())
    assert(sample.debuffSlot:IsShown() and sample.debuffSlot.cleanse:IsShown())
    phase(2)
    assert(not sample.debuffSlot:IsShown())
    choose("partyDispellable",false)
    assert(sample.debuffSlot:IsShown() and not sample.debuffSlot.cleanse:IsShown())
    choose("partyBuffFilter","all")
    assert(slots[3]:IsShown())
    choose("partyBuffFilter","mine")
    assert(slots[2]:IsShown() and not slots[3]:IsShown())
    grouped=true
    fire("GROUP_ROSTER_UPDATE")
    assert(list.live and not list.testing)
    assert(not hots.enabled and groups.buffs.enabled and groups.buffs.filter=="HELPFUL|PLAYER")
    assert(groups.debuffs.filter=="HARMFUL" and groups.debuffs.enabled)
    print("PASS: solo samples distinguish dispellable effects, other players' buffs and HoTs, then restore live units")
end

do
    local row, holder = list.rows[1], list.holder
    local scale = holder.scale
    local function set(key,value)
        local page = key=="style" and 1 or 3
        opt.setValue(opt.pages[page][rowIndex(page,key)],value)
    end
    local function check(w,h,spacing)
        set("partyWidth",w)
        set("partyHeight",h)
        set("partySpacing",spacing)
        assert(holder.scale==scale and holder.width==w and holder.height==5*h+4*(spacing-40))
        assert(opt.value(opt.pages[3][rowIndex(3,"partySpacing")])==(spacing-40).." px")
        local _,_,mw,mh=opt.rect("party")
        assert(mw==w and mh==holder.height)
        for _,r in ipairs(list.rows) do
            assert(r.width==w and r.height==h and r.tile.width==w-(r.flat and 4 or 16))
            assert(r.tile.height==h-(r.flat and 6 or 4))
            assert(r.hp.shield.width==r.hp.w and r.hp.heal.height==r.hp.h and r.hp.over.width==r.hp.w)
            assert(r.cast.frame.width==w-(r.flat and 6 or 63))
            assert(r.hp.frame.width==(r.flat and w-4 or (w-77)/2))
        end
    end
    for _,style in ipairs({"xiv","modern"}) do
        set("style",style)
        check(220,36,64)
        check(380,64,64)
        check(380,64,40)
        set("partyJob",false)
        assert(row.width==380 and row.cast.frame.width==(list.flat and 374 or 345))
        set("partyJob",true)
        check(252,40,40)
    end
    combat=true
    app.store("partyHeight",64)
    list.layout()
    assert(list.layoutPending and row.height==40)
    combat=false
    fire("PLAYER_REGEN_ENABLED")
    assert(row.height==64 and holder.height==320)
    set("partyHeight",40)
    print("PASS: independent party width, height, pitch, gauges and combat deferral in both looks")
    set("partyWidth",268)
    set("partyHeight",44)
    set("partySpacing",46)
    press("PADDDOWN")
    press("PADDDOWN")
    local selected=assert(nav.pick())
    set("partyShape","square")
    assert(row.width==84 and row.height==84 and holder.height==444)
    local fields = {row.name.fs,row.compact.castingName.fs,row.castText.fs,row.health.fs}
    for _,fs in ipairs(fields) do
        function fs:SetWidth(width) self.span=width end
        function fs:SetPoint(point,_,_,dx,dy) self.anchor,self.x,self.y=point,dx,-dy end
    end
    for _,style in ipairs({"xiv","modern"}) do
        set("style",style)
        for _,side in ipairs({72,100}) do
            set("partySquareSize",side)
            assert(holder.width==side and holder.height==side*5+24 and list.ROW_SIZE.pitch==side+6)
            assert(nav.describe()[2]:find(side.." x "..side) and nav.pick()==selected)
            for i,r in ipairs(list.rows) do
                assert(r:GetAttribute("unit")==list.UNITS[i] and r.width==side and r.height==side)
                assert(r.tile.width==side-4 and r.tile.height==side-6)
                assert(r.hp.frame.width==side-4 and r.hp.frame.height==side-6 and r.hp.heal.height==r.hp.h)
                assert(r.mp.frame.width==side-6 and r.cast.frame.width==side-6)
                assert(party.marks[r.tile].soft.keyline[1]:IsShown())
            end
            for _,fs in ipairs(fields) do
                assert(fs.anchor=="CENTER" and fs.x==side/2 and fs.span==side-18)
                assert(fs.x-fs.span/2>8, "combined target stripe must clear the first letter")
                assert(fs.y>6+row.compact.role.width and fs.y<side-10)
            end
            assert(fields[2].y<fields[3].y and fields[3].y<fields[4].y)
            set("partyJob",false)
            assert(not row.compact.role:IsShown() and row.center.width>0)
            set("partyJob",true)
        end
    end
    set("partyShape","rows")
    assert(row.width==268 and row.height==44 and fields[1].anchor=="LEFT" and fields[4].anchor=="RIGHT")
    assert(nav.pick()==selected and app.setting("partySquareSize")==100)
    press("PAD2")
    for _,fs in ipairs(fields) do fs.SetWidth,fs.SetPoint=nil,nil end
    set("partyShape","square")
    command("resetlayout")
    assert(app.setting("partyShape")=="rows" and app.setting("partySquareSize")==84 and holder.height==200)
    print("PASS: square layout keeps unit buttons, readable text lanes, D-pad pick, saved row sizes and reset behavior")
    set("partyOrder","self")
    set("partyWidth",220)
    set("partyHeight",36)
    command("layout")
    opt.select(3)
    opt.input("accept")
    opt.drag(4000,-4000)
    opt.input("accept")
    opt.close()
    set("partyWidth",380)
    set("partyHeight",64)
    set("partySpacing",64)
    assert(app.setting("partyX")+holder.width==app.Layout.width())
    assert(-app.setting("partyY")+holder.height==app.Layout.SCREEN)
    command("layout")
    opt.select(3)
    opt.input("accept")
    opt.input("default")
    assert(holder.width==252 and holder.height==200)
    opt.input("cancel")
    assert(holder.width==380 and holder.height==416)
    assert(app.setting("partyX")+holder.width==app.Layout.width())
    opt.close()
    command("resetlayout")
    assert(holder.width==252 and holder.height==200 and app.setting("partyOrder")=="self")
    set("partyOrder","group")
    print("PASS: edge clamping after resize, mover reset with undo, and layout reset preserving party order")
end

local tint, changed, enabled = .32, nil, true
local skinFont = "EUI-font.ttf"
EllesmereUI = { RegisterSkin = function(name, register)
    assert(name=="AstraPad")
    register({
        GetAccentColor=function() return tint,.68,.71 end,
        GetFont=function() return skinFont, "" end,
        IsEnabled=function() return enabled end,
        OnLooksChanged=function(fn) changed=fn end,
    })
end }
app.handlers.ADDON_LOADED[1]("ADDON_LOADED","EllesmereUI")
assert(app.Theme.linked and app.Theme.accent()==tint and app.Theme.font()=="EUI-font.ttf")
assert(changed and opt.value(opt.pages[1][1]) == "Follow EUI")
skinFont = "missing.ttf"
changed()
assert(app.Theme.font() == app.FONT_BODY)
skinFont = "EUI-font.ttf"
changed()
assert(app.Theme.font() == skinFont)
print("PASS: optional skin font fallback and recovery without a reload")
press("PADDDOWN")
press("PADDDOWN")
assert(nav.pick()=="party1")
command("hotbar")
hit(ui.rows[1])
assert(nav.pick()=="party1" and not view.geo.modern and not list.flat)
hit(ui.rows[1])
assert(nav.pick()=="party1" and view.geo.modern and list.flat)
combat=true
tint=.5
changed()
assert(app.Theme.pending and app.Theme.accent()~=tint)
fire("PLAYER_REGEN_DISABLED")
assert(not opt.open and not ui.menu:IsShown())
combat=false
fire("PLAYER_REGEN_ENABLED")
assert(not app.Theme.pending and app.Theme.accent()==tint)
enabled=false
changed()
assert(not app.Theme.linked and app.Theme.accent()~=tint)
assert(nav.pick()=="party1")
press("PAD2")
print("PASS: optional EUI theme, live party selection, combat deferral, independent fallback")

grouped=false
fire("GROUP_ROSTER_UPDATE")
command("layout")
assert(opt.page==4 and list.testing and opt.ownsPreview)
local function move(key,i)
    local function get(s) return app.setting(key..s) end
    local x,y,scale=get("X"),get("Y"),get("Scale")
    hit(ui.rows[i])
    assert(opt.moving==key and ui.tools:IsShown() and ui.handle:IsShown() and not ui.menu:IsShown())
    opt.input("right")
    opt.input("up")
    hit(ui.fine)
    opt.input("prev")
    assert(get("X")==x+10 and get("Y")==y+10 and get("Scale")==scale-1)
    opt.input("cancel")
    assert(get("X")==x and get("Y")==y and get("Scale")==scale)
    assert(not opt.moving and ui.menu:IsShown())
    hit(ui.rows[i])
    local px,py=200,300
    GetCursorPosition=function() return px,py end
    IsMouseButtonDown=yes
    ui.handle.scripts.OnMouseDown(ui.handle,"LeftButton")
    px,py=240,333
    ui.handle.scripts.OnUpdate()
    ui.handle.scripts.OnMouseUp()
    ui.handle.scripts.OnMouseWheel(ui.handle,1)
    assert(get("X")==x+40 and get("Y")==y+33 and get("Scale")==scale+5)
    hit(ui.done)
    assert(not opt.moving and get("X")==x+40)
    opt.input("down")
    hit(ui.rows[i+1].plus)
    assert(get("Scale")==scale+10)
end
move("xhb",1)
move("party",3)
local oldX=app.setting("partyX")
hit(ui.rows[5])
assert(app.setting("minimapButton")==false)
opt.input("default")
assert(app.setting("minimapButton")==true)
local resetRow=#opt.pages[4]
assert(opt.pages[4][resetRow].reset)
opt.select(rowIndex(4,"xhbXrossScale"))
hit(ui.rows[opt.index].minus)
assert(app.setting("xhbXrossScale")==80)
opt.input("default")
opt.select(rowIndex(4,"xhbXrossSpread"))
hit(ui.rows[opt.index].plus)
assert(app.setting("xhbXrossSpread")==110)
opt.input("default")
assert(app.setting("xhbXrossSpread")==105)
assert(not ui.rows[resetRow]:IsShown() and ui.down:IsShown())
hit(ui.down)
assert(opt.index==resetRow and not opt.confirm and ui.rows[resetRow]:IsShown())
hit(ui.rows[resetRow])
assert(opt.confirm and app.setting("partyX")==oldX and ui.foot.back.caption.text=="Cancel")
opt.input("cancel")
assert(not opt.confirm and app.setting("partyX")==oldX)
hit(ui.rows[resetRow])
hit(ui.rows[resetRow])
assert(app.setting("xhbScale")==100 and app.setting("partyScale")==100 and app.setting("partyX")==24)
opt.close()
assert(not list.testing and not ui.handle:IsShown())
list.toggleTest()
command("frames")
opt.close()
assert(list.testing and not opt.ownsPreview)
list.toggleTest()
assert(not app.Crossbar.lastError,app.Crossbar.lastError)
print("PASS: both layout handles, mouse drag, wheel, D-pad, fine sizing, undo, reset and preview ownership")

local api=app.Integration
assert(registered == api.category and registered and canvas == api.canvas)
local page=api.screen
local function showSettings()
    SettingsPanel:Show()
    if canvas:GetParent()~=SettingsPanel then canvas:SetParent(SettingsPanel) end
    canvas:SetSize(450,480)
    canvas:Show()
    canvas.scripts.OnShow(canvas)
end
local function hideSettings(switch)
    if switch then canvas:SetParent(nil) else SettingsPanel:Hide() end
    canvas:Hide()
    canvas.scripts.OnHide(canvas)
end
local function testQuietSettings()
    local commit, apply, preview, after = app.Binds.commit, opt.setValue, list.preview, C_Timer.After
    local function fail() error("Viewing Settings must not start controller actions") end
    app.Binds.commit, opt.setValue, list.preview, C_Timer.After = fail, fail, fail, fail
    showSettings()
    assert(not opt.open and not list.testing and not api.pending)
    assert(page.menu.scale*page.menu:GetHeight() <= canvas:GetHeight())
    assert(page.menu.scale*page.menu:GetWidth() <= canvas:GetWidth())
    local maxRows = 0
    for i, tab in ipairs(opt.pages) do
        hit(page.tabs[i])
        maxRows = math.max(maxRows,#tab)
        -- Only tabs that exhaust their padding should scale to the height.
        assert(page.menu.scale == math.min(450/492,480/(96+27*#tab+98)))
        local step = page.rows[1]:GetHeight()+2
        assert(step>=27 and step<=40 and page.menu:GetHeight()==96+#tab*step+98)
        if #tab<=8 then assert(step==40) end
        for j,row in ipairs(tab) do
            local control=page.rows[j]
            assert(control:IsShown() and control.name.text==opt.label(row))
            assert(control.value.text==opt.value(row))
            assert(control:GetHeight()==step-2 and control.marker:GetHeight()==step-2)
            assert(control.plus:GetHeight()==step-2 and control.minus:GetHeight()==step-2)
        end
        for j=#tab+1,#page.rows do assert(not page.rows[j]:IsShown()) end
    end
    assert(#page.rows==maxRows and #page.tabs==#opt.pages)
    for _, size in ipairs({{360,320},{640,670},{640,700},{450,480}}) do
        canvas:SetSize(size[1],size[2])
        canvas.scripts.OnSizeChanged(canvas,size[1],size[2])
        for i=#opt.pages,1,-1 do
            hit(page.tabs[i])
            assert(page.menu.scale*page.menu:GetHeight() <= size[2]+.001)
            assert(page.menu.scale*page.menu:GetWidth() <= size[1]+.001)
            assert(page.rows[#opt.pages[i]]:IsShown() and page.launcher:IsVisible())
            if size[2]==700 then
                local step = math.min(40, math.floor((700-96-98)/#opt.pages[i]))
                assert(page.menu.scale==1 and page.rows[1]:GetHeight()==step-2)
            end
        end
    end
    command("triggers")
    AstraPad_OnAddonCompartmentClick("AstraPad","LeftButton")
    assert(SettingsPanel:IsShown() and not opt.open and not api.pending)
    hideSettings()
    hit(page.rows[1])
    hit(page.launcher)
    assert(not api.pending)
    assert(not opt.open and not list.testing)
    app.Binds.commit, opt.setValue, list.preview, C_Timer.After = commit, apply, preview, after
end
testQuietSettings()
print("PASS: Settings canvas fits all pages without claims, previews, automatic launches or panel hooks")

do
    showSettings()
    hit(page.tabs[3])
    local entries=opt.pages[3]
    for i,entry in ipairs(entries) do
        local row=page.rows[i]
        assert(row:IsVisible() and row.plus:IsVisible() and row.minus:IsVisible())
        local before=app.setting(entry.key)
        local step=entry.max and before+entry.step>entry.max and -1 or 1
        hit(step==1 and row.plus or row.minus)
        assert(api.index==i and app.setting(entry.key)~=before and row.value.text==opt.value(entry))
        row.scripts.OnMouseWheel(row,-step)
        assert(app.setting(entry.key)==before and row.value.text==opt.value(entry))
    end
    hideSettings()
    showSettings()
    assert(api.page==3 and api.index==#entries and page.rows[#entries].marker:IsShown())
    local last, before=page.rows[#entries],app.setting(entries[#entries].key)
    combat=true
    hit(last.plus)
    last.scripts.OnMouseWheel(last,-1)
    hit(page.launcher)
    assert(app.setting(entries[#entries].key)==before and not api.pending and not opt.open)
    combat=false
    hit(page.launcher)
    assert(api.pending and api.pending.page==3 and not opt.open)
    hit(page.tabs[5])
    assert(not api.pending and api.index==1 and page.rows[1]:GetHeight()==38)
    hit(page.tabs[3])
    hit(page.launcher)
    local after, handoff = C_Timer.After, nil
    C_Timer.After=function(_,fn) handoff=fn end
    hideSettings()
    C_Timer.After=after
    assert(handoff and not opt.open)
    handoff()
    assert(opt.open and opt.page==3 and not api.pending)
    for i=1,#entries do
        opt.select(i)
        assert(ui.rows[i]:IsVisible() and opt.row()==entries[i])
    end
    opt.close()
    print("PASS: all Party rows support arrows, wheel, reopen, combat guards and controller menu handoff")
end

do
    local draw, calls = ui.drawSettings, 0
    ui.drawSettings = function(...) calls = calls+1 return draw(...) end
    showSettings()
    hit(page.tabs[1])
    calls = 0
    local row = page.rows[rowIndex(1,"buttonHints")]
    hit(row.plus)
    assert(calls == 1)
    hit(row.minus)
    assert(calls == 2)
    hideSettings()
    ui.drawSettings = draw
    print("PASS: embedded controller label changes repaint the Settings page once")
end

do
    local pad=app.Pad
    local index=rowIndex(1,"buttonHints")
    local oldAPI, gamepad = C_GamePad, {labelStyle="Shapes",name="Wireless Controller"}
    local calls=0
    C_GamePad={GetActiveDeviceID=function() return 8 end,
        GetDeviceMappedState=function(id)
            calls=calls+1
            assert(id==8)
            return gamepad
        end}
    showSettings()
    hit(page.tabs[1])
    fire("GAME_PAD_ACTIVE_CHANGED")
    assert(page.rows[index].value.text=="Auto (PS)" and pad.style()=="Shapes")
    local sample=calls
    for i=1,40 do assert(pad.keyName("PAD3")=="Square") end
    assert(sample==calls, "each glyph re-read controller state")
    hit(page.tabs[2])
    assert(page.rows[1].name.text=="Double-tap L2" and page.rows[4].name.text=="Hold R2, then L2")
    hit(page.tabs[1])
    hit(page.rows[index].plus)
    hit(page.rows[index].plus)
    assert(app.db().buttonHints=="shapes" and page.rows[index].value.text=="PlayStation")
    gamepad={labelStyle="Letters",name="Xbox"}
    fire("GAME_PAD_CONNECTED")
    assert(pad.style()=="Shapes" and page.rows[index].value.text=="PlayStation")
    hideSettings()
    command("hotbar")
    assert(ui.foot.left.text.text=="L1" and ui.foot.right.text.text=="R1")
    assert(ui.foot.back.symbol:IsShown() and ui.foot.back.text.text=="Circle")
    assert(ui.tabs[2].left.text=="L2" and ui.tabs[2].right.text=="R2")
    local oldSet,oldRoute=app.Crossbar.baseSet(),app.setting("xhbWXL")
    local claims = app.Binds.claims["xhb-options"]
    opt.select(index)
    hit(ui.rows[index].plus)
    assert(app.db().buttonHints=="nintendo" and ui.foot.accept.text.text=="B")
    assert(not ui.foot.accept.symbol:IsShown() and ui.foot.accept.text:IsShown())
    assert(ui.tabs[2].left.text=="ZL" and ui.tabs[2].right.text=="ZR")
    assert(pad.prompt("{PAD3} {PAD4} X1 X2")=="Y X X1 X2")
    hit(ui.rows[index].plus)
    assert(ui.foot.accept.text.text=="South" and ui.foot.back.text.text=="East")
    assert(ui.foot.back.symbol:IsShown() and not ui.foot.back.text:IsShown())
    opt.input("default")
    assert(app.db().buttonHints==nil and pad.style()=="Letters" and ui.rows[index].value.text=="Auto (Xbox)")
    assert(app.Binds.claims["xhb-options"]==claims and app.Crossbar.baseSet()==oldSet and app.setting("xhbWXL")==oldRoute)
    assert(pad.SLOT_KEYS[5]=="PAD4" and pad.SLOT_KEYS[8]=="PAD1")
    opt.close()
    print("PASS: live controller labels in both menus, caching, overrides, reset and untouched action routes")

    for _, sample in ipairs({
        {"Generic","Steam Controller","Letters"}, {"Generic","DualSense Wireless Controller","Shapes"},
        {"Generic","Nintendo Switch Pro Controller","Nintendo"}, {"Unknown","Unbranded gamepad","Generic"},
        {"Nintendo","","Nintendo"}, {"SHAPES","","Shapes"}, {"Letters","Xbox","Letters"},
    }) do
        gamepad={labelStyle=sample[1],name=sample[2]}
        fire("GAME_PAD_CONFIGS_CHANGED")
        assert(pad.style()==sample[3],sample[2])
    end
    combat=true
    gamepad={labelStyle="Shapes"}
    fire("GAME_PAD_ACTIVE_CHANGED")
    assert(pad.style()=="Letters")
    combat=false
    fire("PLAYER_REGEN_ENABLED")
    assert(pad.style()=="Shapes")
    C_GamePad={GetDeviceMappedState=function() error("unavailable") end}
    fire("GAME_PAD_DISCONNECTED")
    assert(pad.style()=="Shapes")
    C_GamePad={GetDeviceMappedState=function() return {labelStyle="Letters"} end}
    fire("GAME_PAD_CONNECTED")
    assert(pad.style()=="Letters")
    C_GamePad=oldAPI
    print("PASS: automatic families, keyboard fallback, combat deferral, missing mapped state and reconnect")
end

showSettings()
hit(page.tabs[2])
local function layout() return app.setting("xhbDoubleLayout") end
local layoutIndex=rowIndex(2,"xhbDoubleLayout")
assert(layout()=="line" and view.geo.line)
hit(page.rows[layoutIndex].plus)
assert(not opt.open and not view.geo.line and view.geo.modern)
hit(page.tabs[1])
hit(page.rows[1])
assert(not view.geo.line and not view.geo.modern)
hit(page.tabs[2])
hit(page.rows[layoutIndex].minus)
assert(view.geo.line and not view.geo.modern)
hit(page.tabs[1])
hit(page.rows[1])
hit(page.tabs[2])
local routeIndex = rowIndex(2,"xhbWXL")
local route = opt.pages[2][routeIndex]
for i=1,#route.values do
    hit(page.rows[routeIndex].plus)
    assert(page.rows[routeIndex].value.text==opt.value(route))
end
assert(app.setting(route.key)=="2L")
opt.setValue(route,"9Z")
assert(app.setting(route.key)=="2L")
hit(page.tabs[4])
local menuIndex=rowIndex(4,"menuScale")
hit(page.rows[menuIndex].plus)
assert(app.setting("menuScale")==70 and page.rows[menuIndex].value.text=="70%")
hit(page.rows[2].plus)
assert(app.setting("xhbScale")==105)
hit(page.rows[resetRow])
assert(api.confirm and page.rows[resetRow].value.text=="Confirm")
hit(page.launcher)
assert(not api.confirm and app.setting("xhbScale")==105)
hit(page.rows[resetRow])
hit(page.rows[resetRow])
assert(not api.confirm and app.setting("xhbScale")==100)
assert(app.setting("menuScale")==70)
hit(page.rows[menuIndex].minus)
assert(app.setting("menuScale")==65)
print("PASS: embedded Menu size and separate hotbar/party reset")
hit(page.rows[5])
assert(not app.setting("minimapButton"))
hideSettings()
command("minimap")
assert(app.setting("minimapButton"))
command("triggers")
opt.select(layoutIndex)
hit(ui.rows[layoutIndex].plus)
assert(layout()=="cross" and not view.geo.line)
opt.close()
print("PASS: canvas and controller share live settings, route validation, minimap and reset confirmation")

do
    local before = app.setting("xhbWXL")
    command("forms")
    assert(opt.open and opt.page==5 and not list.testing and app.setting("xhbForms"))
    hit(ui.rows[1])
    assert(app.db().xhbForms==false)
    assert(ui.rows[2].value.text=="Follow page" and ui.rows[3].value.text=="Set 5")
    opt.select(2)
    hit(ui.rows[2].plus)
    opt.select(3)
    hit(ui.rows[3].minus)
    assert(app.setting("xhbStealthSet")==1 and app.setting("xhbForm1")==4)
    assert(not app.setting("xhbForms") and app.Crossbar.registeredForms=="0")
    opt.close()
    showSettings()
    hit(page.tabs[5])
    assert(page.rows[2].value.text=="Set 1" and page.rows[3].value.text=="Set 4")
    hit(page.rows[1])
    assert(app.setting("xhbForms") and app.Crossbar.registeredForms:find("[stealth] 51",1,true))
    assert(app.Crossbar.registeredForms:find("[bonusbar:1] 14",1,true))
    hit(page.rows[1])
    hit(page.rows[2].minus)
    hit(page.rows[3].plus)
    hideSettings()
    assert(not app.setting("xhbForms") and app.Crossbar.registeredForms=="0")
    assert(app.setting("xhbWXL")==before and app.setting("xhbStealthSet")==0 and app.setting("xhbForm1")==5)
    print("PASS: /apad forms and embedded Forms page share default-on mappings with persistent opt-out")
end

local function hideAndWait(switch)
    local after, callback = C_Timer.After, nil
    C_Timer.After=function(delay, fn) assert(delay==0 and not callback) callback=fn end
    hideSettings(switch)
    C_Timer.After=after
    assert(not opt.open and callback)
    return callback
end
showSettings()
hit(page.tabs[4])
hit(page.rows[1])
assert(SettingsPanel:IsShown() and not opt.open and api.pending and page.hint.text:find("Close Options"))
local afterSwitch = hideAndWait(true)
afterSwitch()
assert(not api.pending and not opt.open)
showSettings()
hit(page.launcher)
local reopened = hideAndWait()
showSettings()
reopened()
assert(not api.pending and not opt.open)
hit(page.rows[3])
hit(page.launcher)
assert(not api.pending and not opt.open)
hit(page.rows[3])
local interrupted = hideAndWait()
combat=true
interrupted()
assert(not api.pending and not opt.open)
showSettings()
hit(page.rows[1])
hit(page.rows[2].plus)
assert(not api.pending and app.setting("xhbScale")==100)
combat=false
hit(page.rows[3])
local openMover=hideAndWait()
openMover()
assert(opt.open and opt.moving=="party" and list.testing)
opt.input("cancel")
opt.close()
assert(not list.testing)
showSettings()
hit(page.tabs[2])
hit(page.launcher)
assert(SettingsPanel:IsShown() and not opt.open and api.pending)
hideAndWait()()
assert(opt.open and opt.page==2 and not api.pending)
local returns=0
function api.category:GetID() return 4321 end
function Settings.OpenToCategory(id)
    assert(id==4321 and not opt.open and not app.Binds.claims["xhb-options"])
    returns=returns+1
end
assert(ui.foot.back.caption.text=="Back")
hit(ui.foot.back)
assert(returns==1)
AstraPad_OnAddonCompartmentClick("AstraPad","RightButton")
assert(opt.open and opt.page==2 and ui.foot.back.caption.text=="Close")
opt.input("cancel")
assert(not opt.open and returns==1)
AstraPad_OnAddonCompartmentClick("AstraPad","RightButton")
AstraPad_OnAddonCompartmentClick("AstraPad","LeftButton")
assert(not opt.open and returns==1)
print("PASS: explicit handoff on normal close, category switch, combat cancellation and addon compartment")

local look = "eui"
enabled=true
EllesmereUI.RenderedLook=function() return look end
for _, key in ipairs({"forever","blizzard","classic","eui"}) do
    look=key
    changed()
    local actual=key=="eui" and "ellesmere" or key
    assert(app.Theme.skinKey()==actual and app.Theme.skinKey("party")==actual)
    assert(not view.geo.line and list.flat)
    assert(list.skinKey==actual)
    for _, row in ipairs(list.rows) do
        local v=row.compact
        assert(v.skinKey==actual and v.border.shown==(actual~="ellesmere"))
        assert(v.gleam.shown==(actual=="forever" or actual=="blizzard"))
    end
end
look=false
EllesmereUI._ModuleNS={
    EllesmereUIActionBars={AB_Style=function() return "blizzard" end, AB_Forever=yes},
    EllesmereUIUnitFrames={UF_Style=function() return "classic" end},
}
changed()
assert(app.Theme.title()=="WoW Forever" and app.Theme.title("party")=="Classic WoW UI")
command("hotbar")
assert(ui.subtitle.text:find("Mixed") and ui.hint.text:find("Classic WoW UI"))
opt.close()
EllesmereUI._ModuleNS.EllesmereUIRaidFrames={RF_Style=function() return "eui" end}
changed()
assert(app.Theme.skinKey("party")=="ellesmere")
EllesmereUI._ModuleNS=nil
EllesmereUI.RenderedLook=function() error("unavailable") end
changed()
assert(app.Theme.skinKey()=="ellesmere" and layout()=="cross")
print("PASS: four EUI styles, mixed modules, disabled raid frame fallback, independent double-tap setting")

-- Changing only the shoulder's emulated modifier must update both the
-- held hotbar and the two-shoulder shortcuts without altering the triggers.
do
    local old = C_CVar
    local pad, bar = app.Pad, app.Crossbar
    local h = bar.header
    local mods = {GamePadEmulateAlt=pad.LEFT_TRIGGER, GamePadEmulateShift=pad.RIGHT_TRIGGER}
    C_CVar = {GetCVar=function(name) return mods[name] or "NONE" end}
    local function verify(expected)
        local variants, shortcuts = {}, {}
        assert(h:GetAttribute("xiv-nvar")==#expected and #pad.prefixes()==#expected)
        for i=1,#expected do
            variants[h:GetAttribute("xiv-key-1-"..i)] = true
        end
        for i=1,h:GetAttribute("xiv-nlayer") do
            shortcuts[h:GetAttribute("xiv-layer-key-"..i)] = true
        end
        for _,prefix in ipairs(expected) do
            local key=prefix.."PADDUP"
            assert(variants[key] and shortcuts[key], "Missing D-pad variant "..key)
        end
    end
    local triggers = {"","ALT-","SHIFT-","ALT-SHIFT-"}
    fire("CVAR_UPDATE","GamePadEmulateAlt")
    verify(triggers)
    local driver=bar.modsDriver
    mods.GamePadEmulateCtrl=app.Controls.L1
    fire("GAME_PAD_ACTIVE_CHANGED")
    verify(pad.ALL_PREFIXES)
    assert(bar.modsDriver==driver and not driver:find("ctrl"))
    mods.GamePadEmulateCtrl="PADLSTICK"
    fire("GAME_PAD_CONFIGS_CHANGED")
    verify(triggers)
    mods.GamePadEmulateCtrl=app.Controls.L1
    fire("CVAR_UPDATE","GAME_PAD_EMULATE_CTRL")
    verify(pad.ALL_PREFIXES)
    mods.GamePadEmulateAlt,mods.GamePadEmulateShift=pad.RIGHT_TRIGGER,pad.LEFT_TRIGGER
    fire("GAME_PAD_ACTIVE_CHANGED")
    verify(pad.ALL_PREFIXES)
    assert(bar.modsDriver~=driver and bar.modsDriver==pad.modsDriver())
    combat=true
    mods.GamePadEmulateCtrl=nil
    fire("CVAR_UPDATE","GamePadEmulateCtrl")
    assert(h:GetAttribute("xiv-nvar")==8)
    combat=false
    fire("PLAYER_REGEN_ENABLED")
    verify(triggers)
    mods.GamePadEmulateAlt,mods.GamePadEmulateShift=nil,app.Controls.L1
    fire("GAME_PAD_CONFIGS_CHANGED")
    verify({"","SHIFT-"})
    assert(bar.modsDriver=="none" and nav.header:GetAttribute("xiv-lb-prefix")=="SHIFT")
    C_CVar=old
    fire("CVAR_UPDATE","GamePadEmulateShift")
    verify({""})
    assert(nav.header:GetAttribute("xiv-lb-prefix")==nil)
    print("PASS: LB variants for held bars and shortcuts follow device and modifier changes after combat")
end
