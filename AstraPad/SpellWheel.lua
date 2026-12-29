local _, app = ...
local bar, view, theme = app.Crossbar, app.CrossbarView, app.Theme
local wheel = {}
app.SpellWheel = wheel
local art = app.MEDIA.."Textures\\Menu\\"
local SIZE, RADIUS, ICON = 256, 60, 34
local currentList, displayState
local combatDisplays = {}

-- The system setting creates button events from stick motion. Native
-- flyouts listen for an analog stick and dismiss on button presses.
local AXES = "GamePadStickAxisButtons"
local owned,axisQueued
local function nativeOpen()
    return app.ClassWheels and app.ClassWheels.current()
end

local function axisValue()
    return tonumber(app.ask(C_CVar and C_CVar.GetCVar or GetCVar,AXES))
end

local function canEnable()
    return C_CVar and C_CVar.SetTempCVar and C_CVar.RemoveTempCVar
end

local function syncAxes()
    local want = bar.enabled and wheel.owner and not wheel.combat and not nativeOpen()
    local change
    if not InCombatLockdown() then
        if want and not owned and axisValue() == 0 and canEnable() then
            local ok,result = pcall(C_CVar.SetTempCVar,AXES,"1")
            if ok and result ~= false then owned,change = true,true end
        elseif not want and owned then
            local ok,result = pcall(C_CVar.RemoveTempCVar,AXES)
            if ok and result ~= false then owned,change = nil,true end
        end
        if change then app.ask(C_GamePad and C_GamePad.ApplyConfigs) end
    end
    wheel.axes = want and axisValue() == 1 or false
end

-- Run outside the protected key handler. A quick open/cancel in one
-- frame should leave the controller configuration unchanged.
local function queueAxes()
    if axisQueued then return end
    axisQueued = true
    C_Timer.After(0,function()
        axisQueued = nil
        syncAxes()
    end)
end

-- Snapshot the pressed slot in UIParent units before trigger release can
-- hide the upper row or move the two-trigger group.
local function place(f, slot)
    local x,y = slot:GetCenter()
    if not x or not y then return false end
    local ratio = slot:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local width,height = UIParent:GetWidth(),UIParent:GetHeight()
    x, y = x*ratio, y*ratio
    -- Shrink first so a low hotbar can remain centered on its spell.
    local nearest = math.min(x,width-x,y,height-y)
    local scale = math.max(.70,math.min(1,nearest/(SIZE/2)))
    local inset = SIZE/2 * scale
    x = math.max(inset,math.min(width-inset,x)) / scale
    y = math.max(inset,math.min(height-inset,y)) / scale
    f:ClearAllPoints()
    f:SetScale(scale)
    f:SetPoint("CENTER",UIParent,"BOTTOMLEFT",x,y)
    f.centerX, f.screenWidth, f.labelAbove = x, width/scale, y < 150
    return true
end

local function picture(f, path, layer, size)
    local t = f:CreateTexture(nil, layer)
    t:SetTexture(path)
    t:SetSize(size, size)
    t:SetPoint("CENTER")
    return t
end

local function newSlot(parent, i)
    local angle = (i-1)*math.pi/4
    local s = CreateFrame("Frame", nil, parent)
    s:EnableMouse(false)
    s:SetSize(ICON, ICON)
    s:SetPoint("CENTER", parent, "CENTER", math.floor(RADIUS*math.sin(angle)+0.5),
        math.floor(RADIUS*math.cos(angle)+0.5))
    s.skin, s.filled = {}, true
    s.edge = s:CreateTexture(nil, "BACKGROUND")
    s.edge:SetSize(ICON+2,ICON+2)
    s.edge:SetPoint("CENTER")
    s.icon = s:CreateTexture(nil, "ARTWORK")
    s.icon:SetAllPoints()
    s.gloss = view.draw.art(s,"ARTWORK",view.FRAME,view.FRAME.frame,1)
    s.gloss:SetAllPoints()
    s.mask = s:CreateMaskTexture()
    s.mask:SetTexture(view.MASK,"CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")
    s.mask:SetAllPoints()
    return s
end

local function styleSlot(s, key)
    if s.look == key then return end
    if s.look == "xiv" then s.icon:RemoveMaskTexture(s.mask) end
    view.draw.stockRing(s,key,ICON)
    if key == "xiv" then s.icon:AddMaskTexture(s.mask) end
    local inset = key == "xiv" and .06 or key == "ellesmere" and .08 or 0
    s.icon:SetTexCoord(inset,1-inset,inset,1-inset)
    s.edge:SetShown(not s.skin.native and key ~= "xiv")
    s.gloss:SetShown(key == "xiv")
    s.look = key
end

local function build()
    if wheel.frame then return wheel.frame end
    local f = CreateFrame("Frame", "AstraPadSpellWheel", UIParent)
    f:Hide()
    f:SetScript("OnHide",function()
        if displayState and wheel.owner and not InCombatLockdown() then
            displayState:SetAttribute("visible",nil)
        end
    end)
    f:EnableMouse(false)
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    if f.EnableGamePadStick then
        f:SetScript("OnGamepadStick",function(self,stick)
            return stick ~= "Camera" or not wheel.owner or not self:IsShown() or not not nativeOpen()
        end)
        f:EnableGamePadStick(false)
    end
    f:SetSize(SIZE, SIZE)
    f.dial = picture(f,art.."SpellWheel","BACKGROUND",SIZE)
    f.focus = picture(f,art.."SpellFocus","BORDER",SIZE)
    f.hub = picture(f,app.ICON,"ARTWORK",34)
    f.hubMask = f:CreateMaskTexture()
    f.hubMask:SetTexture(view.MASK,"CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")
    f.hubMask:SetAllPoints(f.hub)
    f.hub:AddMaskTexture(f.hubMask)
    f.slots = {}
    for i=1,8 do f.slots[i] = newSlot(f,i) end
    f.nameplate = CreateFrame("Frame",nil,f)
    f.nameplate:EnableMouse(false)
    f.nameplate:SetSize(168,27)
    f.label = f.nameplate:CreateFontString(nil,"OVERLAY")
    f.label:SetPoint("CENTER")
    f.label:SetShadowColor(0,0,0,1)
    f.label:SetShadowOffset(1,-1)
    wheel.frame = f
    return f
end

local function stop()
    wheel.owner, wheel.selected, currentList, wheel.combat = nil, nil, nil, nil
    if wheel.frame then
        wheel.frame:Hide()
        if wheel.frame.EnableGamePadStick then wheel.frame:EnableGamePadStick(false) end
    end
end

local function highlight(index)
    if not currentList then return end
    local f = wheel.frame
    local selected = currentList.slots[index]
    local slot = selected and f.slots[index]
    wheel.selected = slot and index or nil
    f.focus:SetShown(slot ~= nil)
    if slot then
        local a = (index-1)*math.pi/4
        local c,s = math.cos(a)/2,math.sin(a)/2
        f.focus:SetTexCoord(.5-c-s,.5+s-c, .5-c+s,.5+s+c, .5+c-s,.5-s-c, .5+c+s,.5-s+c)
    end
    for _,s in ipairs(f.slots) do
        s:SetScale(s==slot and 1.12 or 1)
        s:SetAlpha(slot and s~=slot and .74 or 1)
    end
    f.hub:SetTexture(slot and selected.icon or currentList.icon or app.ICON)
    f.label:SetText(slot and selected.name or currentList.title or "Choose a spell")
    local w = math.max(126,f.label:GetStringWidth()+26)
    local x = math.max(w/2,math.min(f.screenWidth-w/2,f.centerX))
    f.nameplate:SetSize(w,27)
    f.nameplate:ClearAllPoints()
    f.nameplate:SetPoint(f.labelAbove and "BOTTOM" or "TOP",f,"CENTER",
        x-f.centerX,f.labelAbove and 119 or -119)
end

local function display(list,index,mode)
    stop()
    local anchor = view.slotForPress(index,mode)
    if not anchor or not list or not list.id or not list.slots then return false end
    local f = build()
    if not place(f,anchor) then return false end
    local modern = theme.modern()
    local key = modern and theme.skinKey() or "xiv"
    local r,g,b = 1,.80,.38
    if modern then r,g,b = theme.accent() end
    f.focus:SetVertexColor(r,g,b)
    f.label:SetFont(theme.font(app.FONT_BODY),14,"")
    f.label:SetTextColor(r,g,b)
    if modern then theme.panel(f.nameplate,false) end
    for _,t in ipairs(f.nameplate.astraPanel or {}) do t:SetShown(modern) end
    -- Retain gaps where a spell is not learned so stick directions stay fixed.
    local any = false
    for i,slot in ipairs(f.slots) do
        local entry = list.slots[i]
        slot:SetShown(entry ~= nil)
        if entry then
            any = true
            styleSlot(slot,key)
            slot.edge:SetColorTexture(.025,.03,.045,1)
            slot.icon:SetTexture(entry.icon or app.ICON)
        end
    end
    if not any then return false end
    wheel.owner, currentList = list.id, list
    highlight(nil)
    f:Show()
    if not f:IsVisible() then return false end
    if f.EnableGamePadStick and not nativeOpen() then f:EnableGamePadStick(true) end
    return true
end

wheel.openVisual, wheel.highlight, wheel.stop = display, highlight, stop

-- Combat uses pre-painted protected panels. No insecure callback has to
-- acknowledge a selection or change a protected attribute during lockdown.
-- Their fixed anchor avoids moving a protected frame as trigger rows move.
function wheel.prepareCombat(h, list)
    if InCombatLockdown() or not view.root then return end
    local f = combatDisplays[list.id]
    if not f then
        f = CreateFrame("Frame", nil, UIParent, "SecureHandlerBaseTemplate")
        f:SetSize(SIZE,SIZE)
        f:SetPoint("CENTER",UIParent,"CENTER",0,-120)
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:EnableMouse(false)
        f:Hide()
        f.dial = picture(f,art.."SpellWheel","BACKGROUND",SIZE)
        f.slots, f.choices = {}, {}
        local capture = CreateFrame("Frame",nil,f)
        capture:SetAllPoints()
        capture:EnableMouse(false)
        f.capture = capture
        if capture.EnableGamePadStick then
            capture:SetScript("OnGamepadStick",function(_,stick)
                return stick ~= "Camera" or not wheel.combat or not not nativeOpen()
            end)
            capture:EnableGamePadStick(true)
        end
        for i=1,8 do
            f.slots[i] = newSlot(f,i)
            local marker = CreateFrame("Frame",nil,f,"SecureHandlerBaseTemplate")
            marker:SetAllPoints(f)
            marker:SetFrameLevel(f:GetFrameLevel()+4)
            marker:EnableMouse(false)
            marker.focus = picture(marker,art.."SpellFocus","OVERLAY",SIZE)
            local a = (i-1)*math.pi/4
            local c,t = math.cos(a)/2,math.sin(a)/2
            marker.focus:SetTexCoord(.5-c-t,.5+t-c, .5-c+t,.5+t+c, .5+c-t,.5-t-c, .5+c+t,.5-t+c)
            marker.label = marker:CreateFontString(nil,"OVERLAY")
            marker.label:SetPoint("TOP",marker,"CENTER",0,-95)
            marker.label:SetShadowColor(0,0,0,1)
            marker.label:SetShadowOffset(1,-1)
            marker:Hide()
            f.choices[i] = marker
            f:SetFrameRef("choice-"..i,marker)
        end
        f.title = f:CreateFontString(nil,"OVERLAY")
        f.title:SetPoint("BOTTOM",f,"CENTER",0,95)
        f.title:SetShadowColor(0,0,0,1)
        f.title:SetShadowOffset(1,-1)
        f.hint = f:CreateFontString(nil,"OVERLAY")
        f.hint:SetPoint("TOP",f,"CENTER",0,-115)
        f.hint:SetShadowColor(0,0,0,1)
        f.hint:SetShadowOffset(1,-1)
        combatDisplays[list.id] = f
    end
    local modern = theme.modern()
    local key = modern and theme.skinKey() or "xiv"
    local r,g,b = 1,.80,.38
    if modern then r,g,b = theme.accent() end
    f.title:SetFont(theme.font(app.FONT_BODY),14,"")
    f.title:SetTextColor(r,g,b)
    f.title:SetText(list.title or "Choose a spell")
    f.hint:SetFont(theme.font(app.FONT_BODY),11,"")
    f.hint:SetTextColor(r,g,b)
    f.hint:SetText(app.Pad.prompt("{PAD1}").." Confirm   "..app.Pad.prompt("{PAD2}").." Cancel")
    for i,slot in ipairs(f.slots) do
        local entry = list.slots[i]
        slot:SetShown(entry ~= nil)
        if entry then
            styleSlot(slot,key)
            slot.edge:SetColorTexture(.025,.03,.045,1)
            slot.icon:SetTexture(entry.icon or app.ICON)
        end
        local marker = f.choices[i]
        marker.focus:SetVertexColor(r,g,b)
        marker.label:SetFont(theme.font(app.FONT_BODY),14,"")
        marker.label:SetTextColor(r,g,b)
        marker.label:SetText(entry and entry.name or "")
        marker:Hide()
    end
    f:Hide()
    h:SetFrameRef("ap-combat-"..list.id,f)
    h:SetAttribute("ap-combat-ready-"..list.id,true)
end


-- A separate protected frame acknowledges a complete paint without
-- re-entering the header's attribute handler. A failed paint cannot
-- supply a spell, a sector or a key binding to secure code.
local lists = {}
local function changed(name,value)
    if name == "ap-choice" then
        if not value or not wheel.owner or nativeOpen() then return end
        if wheel.combat then
            wheel.selected = value
            return
        end
        if InCombatLockdown() then return end
        wheel.highlight(value)
    elseif value then
        local h = bar.header
        wheel.id, wheel.last = value, "open"
        if h:GetAttribute("ap-combat") then
            wheel.owner, wheel.combat, wheel.selected = value, true, nil
            return
        end
        if InCombatLockdown() or nativeOpen() then
            wheel.last = "unavailable"
            return
        end
        if not wheel.openVisual(lists[value],h:GetAttribute("ap-index"),h:GetAttribute("ap-mode")) then
            wheel.last = "missing slot anchor"
            return
        end
    else
        wheel.stop()
        if wheel.last == "open" then wheel.last = "closed" end
        return
    end
    if wheel.owner and not InCombatLockdown() then displayState:SetAttribute("visible",1) end
end

local lastNotice
function wheel.changed(name,value)
    if name == "ap-denied" then
        if not value then return end
        wheel.id, wheel.last = value, "combat"
        local now = GetTime()
        if not lastNotice or now - lastNotice >= 3 then
            lastNotice = now
            app.say("Spell group not prepared for combat. Open it again after combat, or bind an individual spell.")
        end
        return
    end
    local ok,err = pcall(changed,name,value)
    if not ok then
        pcall(wheel.stop)
        wheel.last,bar.lastError = "display error","Spell wheel: "..tostring(err)
    end
    if name == "ap-wheel" or not ok then
        wheel.axes = wheel.owner and not wheel.combat and axisValue() == 1 or false
        queueAxes()
    end
end

local OPEN = [[
    local id, action, index, mode = ...
    local fighting = PlayerInCombat()
    if fighting and not self:GetAttribute("ap-combat-ready-" .. id) then
        self:SetAttribute("ap-denied", nil)
        self:SetAttribute("ap-denied", id)
        return
    end
    if self:RunAttribute("ap-native") then return end
    if SecureCmdOptionParse("[@player,dead] 1; 0") == "1" then return end
    self:GetFrameRef("ap-display"):SetAttribute("visible", nil)
    self:SetAttribute("ap-input", nil)
    self:SetAttribute("ap-combat", fighting and 1 or nil)
    self:SetAttribute("ap-action", action)
    self:SetAttribute("ap-index", index)
    self:SetAttribute("ap-mode", mode)
    self:SetAttribute("ap-choice", nil)
    self:SetAttribute("ap-ticks", 0)
    if fighting then
        local f = self:GetFrameRef("ap-combat-" .. id)
        if not f then self:SetAttribute("ap-combat", nil); return end
        for i = 1,8 do f:GetFrameRef("choice-" .. i):Hide() end
        f:Show()
    end
    self:SetAttribute("ap-wheel", id)
    if not self:RunAttribute("ap-live") then return end
    self:RunAttribute("xiv-apply")
    self:SetAttribute("state-xivtick", "tick")
]]

local CLOSE = [[
    if self:GetAttribute("ap-combat") then
        local id = self:GetAttribute("ap-wheel")
        local f = id and self:GetFrameRef("ap-combat-" .. id)
        if f then f:Hide() end
    end
    self:SetAttribute("ap-combat", nil)
    self:GetFrameRef("ap-display"):SetAttribute("visible", nil)
    self:SetAttribute("ap-wheel", nil)
    self:SetAttribute("ap-choice", nil)
    self:SetAttribute("ap-armed", nil)
    self:SetAttribute("ap-dpad", nil)
    for i = 1,4 do self:SetAttribute("ap-held-" .. i, nil) end
]]

-- Native class/pet popups always win. Only cached protected native frames
-- are read by restricted code; never modify Blizzard's popup or bindings.
local NATIVE = [[
    for i = 1,3 do
        local f = self:GetFrameRef("ap-native-" .. i)
        if f and f:IsShown() then return true end
    end
]]

local LIVE = [[
    local id = self:GetAttribute("ap-wheel")
    if not id then return end
    local fighting = PlayerInCombat()
    local safe = not self:RunAttribute("ap-native") and SecureCmdOptionParse("[@player,dead] 1; 0") ~= "1"
    if safe then
        local f = self:GetAttribute("ap-combat") and self:GetFrameRef("ap-combat-" .. id)
        local pad = fighting and GetGamePadState()
        local stick = pad and pad.sticks and pad.sticks[self:GetAttribute("ap-stick")]
        local visible = fighting and f and f:IsVisible() and stick
            or not fighting and not self:GetAttribute("ap-combat") and self:GetFrameRef("ap-display"):GetAttribute("visible")
        if visible then
            local kind, current = GetActionInfo(self:GetAttribute("ap-action"))
            if kind == "flyout" and current == id then return id end
        end
    end
    self:RunAttribute("ap-close")
    self:RunAttribute("xiv-apply")
]]

local SELECT = [[
    local choice = ...
    if self:GetAttribute("ap-choice") == choice then return true end
    local id = self:RunAttribute("ap-live")
    if not id then return end
    if self:GetAttribute("ap-combat") then
        local f = self:GetFrameRef("ap-combat-" .. id)
        if not f then return end
        local old = self:GetAttribute("ap-choice")
        if old then f:GetFrameRef("choice-" .. old):Hide() end
        if choice and self:GetAttribute("ap-spell-" .. id .. "-" .. choice) then
            f:GetFrameRef("choice-" .. choice):Show()
        end
    else
        self:GetFrameRef("ap-display"):SetAttribute("visible", nil)
    end
    self:SetAttribute("ap-choice", choice)
    return self:RunAttribute("ap-live")
]]

local BIND = [[
    for i = 1,self:GetAttribute("ap-nkeys") do
        if not self:GetAttribute("ap-combat") or not self:GetAttribute("ap-axis-key-" .. i) then
            self:SetBindingClick(true, self:GetAttribute("ap-key-" .. i), self:GetAttribute("ap-button-" .. i))
        end
    end
]]

-- Eight equal sectors, clockwise from twelve o'clock. tan(22.5 degrees)
-- separates a cardinal from a diagonal. Keep the last aim through neutral.
local AIM = [[
    local pad = GetGamePadState()
    local stick = pad and pad.sticks and pad.sticks[self:GetAttribute("ap-stick")]
    if not stick then return end
    local x,y = stick.x, stick.y
    local length2 = x*x + y*y
    if length2 < 0.25 then
        if self:GetAttribute("ap-dpad") then self:SetAttribute("ap-dpad", nil) end
        return length2
    end
    if self:GetAttribute("ap-dpad") then return end
    local ax,ay = x < 0 and -x or x, y < 0 and -y or y
    local choice
    if ax < ay * 0.41421356 then
        choice = y > 0 and 1 or 5
    elseif ay < ax * 0.41421356 then
        choice = x > 0 and 3 or 7
    elseif y > 0 then
        choice = x > 0 and 2 or 8
    else
        choice = x > 0 and 4 or 6
    end
    if self:RunAttribute("ap-select", choice) then return length2 end
]]

-- Sample only while open, using the existing secure crossbar state driver.
-- This also supports a controller which has no digital stick transitions.
local POLL = [[
    if not self:RunAttribute("ap-live") then return end
    local ticks = self:GetAttribute("ap-ticks") + 1
    if ticks >= 200 then
        self:RunAttribute("ap-close")
        self:RunAttribute("xiv-apply")
        return
    end
    self:SetAttribute("ap-ticks", ticks)
    local magnitude = self:RunAttribute("ap-aim")
    if magnitude and magnitude >= 0.25 and not self:GetAttribute("ap-armed") then
        for i = 1,4 do
            if self:GetAttribute("ap-held-" .. i) then
                self:SetAttribute("ap-armed", 1)
                break
            end
        end
    end
]]

-- Only a physical stick-direction key up or a fresh Confirm press can
-- reach the secure spell action. Never cast on the opening key's release.
local INPUT = [[
    self:SetAttribute("type", nil)
    self:SetAttribute("spell", nil)
    local h = owner
    local id = h:RunAttribute("ap-live")
    if not id then return false end
    local axis = self:GetAttribute("ap-axis")
    local op = self:GetAttribute("ap-op")
    if not axis and not down then return false end
    h:SetAttribute("ap-input", axis and ("axis "..axis..(down and " down" or " up")) or op)
    h:SetAttribute("ap-ticks", 0)
    if op == "cancel" then
        h:RunAttribute("ap-close")
        h:RunAttribute("xiv-apply")
        return false
    end
    if axis then
        if h:GetAttribute("ap-combat") then return false end
        local key = "ap-held-" .. axis
        if down then
            h:SetAttribute(key, 1)
            local length2 = h:RunAttribute("ap-aim")
            if length2 and length2 >= 0.25 then h:SetAttribute("ap-armed", 1) end
            return false
        end
        if not h:GetAttribute(key) then return false end
        h:SetAttribute(key, nil)
        for i = 1,4 do
            if h:GetAttribute("ap-held-" .. i) then return false end
        end
        if not h:GetAttribute("ap-armed") then
            if h:GetAttribute("ap-dpad") then h:RunAttribute("ap-aim") end
            return false
        end
        h:SetAttribute("ap-armed", nil)
        local pad = GetGamePadState()
        local stick = pad and pad.sticks and pad.sticks[h:GetAttribute("ap-stick")]
        if not stick or stick.x*stick.x + stick.y*stick.y > 0.5 then return false end
    elseif op == "next" or op == "prev" then
        h:SetAttribute("ap-armed", nil)
        local pad = GetGamePadState()
        local stick = pad and pad.sticks and pad.sticks[h:GetAttribute("ap-stick")]
        h:SetAttribute("ap-dpad", stick and stick.x*stick.x + stick.y*stick.y >= 0.25 and 1 or nil)
        local step = op == "next" and 1 or -1
        local i = h:GetAttribute("ap-choice") or (step == 1 and 0 or 1)
        for count = 1,8 do
            i = (i - 1 + step) % 8 + 1
            if h:GetAttribute("ap-spell-" .. id .. "-" .. i) then
                h:RunAttribute("ap-select", i)
                break
            end
        end
        return false
    elseif op ~= "confirm" then
        return false
    end
    local choice = h:GetAttribute("ap-choice")
    local spell = choice and h:GetAttribute("ap-spell-" .. id .. "-" .. choice)
    if not spell then return false end
    if h:GetAttribute("ap-combat") then
        local f = h:GetFrameRef("ap-combat-" .. id)
        local marker = f and f:GetFrameRef("choice-" .. choice)
        if not marker or not marker:IsVisible() then
            h:RunAttribute("ap-close")
            h:RunAttribute("xiv-apply")
            return false
        end
    end
    h:RunAttribute("ap-close")
    h:RunAttribute("xiv-apply")
    self:SetAttribute("spell", spell)
    self:SetAttribute("type", "spell")
]]

local controls = {
    {"PAD1","confirm"}, {"PAD2","cancel"}, {"PAD3","cancel"}, {"PAD4","cancel"},
    {"PADDLEFT","prev"}, {"PADDRIGHT","next"}, {"PADDUP","prev"}, {"PADDDOWN","next"},
    {"PADRSTICKUP",1}, {"PADRSTICKRIGHT",2}, {"PADRSTICKDOWN",3}, {"PADRSTICKLEFT",4},
}

local function setup(h)
    displayState = CreateFrame("Frame",nil,UIParent,"SecureHandlerBaseTemplate")
    h:SetFrameRef("ap-display",displayState)
    h:SetAttribute("ap-open",OPEN)
    h:SetAttribute("ap-close",CLOSE)
    h:SetAttribute("ap-live",LIVE)
    h:SetAttribute("ap-native",NATIVE)
    h:SetAttribute("ap-select",SELECT)
    h:SetAttribute("ap-bind",BIND)
    h:SetAttribute("ap-aim",AIM)
    h:SetAttribute("ap-poll",POLL)
    for i,control in ipairs(controls) do
        local op = control[2]
        local b = CreateFrame("Button","AstraPadWheelKey"..i,h,"SecureActionButtonTemplate")
        if type(op) == "number" then
            b:RegisterForClicks("AnyDown","AnyUp")
            b:SetAttribute("useOnKeyDown",false)
            b:SetAttribute("ap-axis",op)
        else
            b:RegisterForClicks("AnyDown")
            b:SetAttribute("useOnKeyDown",true)
            b:SetAttribute("ap-op",op)
        end
        SecureHandlerWrapScript(b,"OnClick",h,INPUT)
    end
    wheel.ready = true
end

-- Keep spell IDs and visible sectors in one snapshot. Refresh only outside
-- lockdown. A missing rank or an empty pet slot still occupies its sector.
local function readGroup(id)
    local title,_,count,known = GetFlyoutInfo(id)
    if not count or known == false then return end
    local slots,sector,previous = {},0,nil
    for i = 1,count do
        local spell,override,learned,name,spec = GetFlyoutSlotInfo(id,i)
        name = name or app.ask(C_Spell.GetSpellName,spell) or spell
        if not name or previous ~= name then sector = sector+1 end
        previous = name
        if sector > 8 then break end
        if learned and spell and spell > 0 and (not spec or spec == 0) then
            local pet,petName
            if GetCallPetSpellInfo then pet,petName = GetCallPetSpellInfo(spell) end
            if not pet or (petName and petName ~= "") then
                local shown = override and override > 0 and override or spell
                local level = app.ask(C_Spell.GetSpellLevelLearned,spell) or 0
                if not slots[sector] or slots[sector].level <= level then
                    slots[sector] = {spell=spell, level=level, name=petName or name,
                        icon=app.ask(C_Spell.GetSpellTexture,shown) or app.ask(C_Spell.GetSpellTexture,spell)}
                end
            end
        end
    end
    if next(slots) then
        return {id=id,title=title,slots=slots,icon=app.ask(C_Flyout and C_Flyout.GetFlyoutTexture,id)}
    end
end

local function eachGroup(visit)
    local map = bar.slotMap()
    local function scan(label,slots)
        for i,slot in ipairs(slots) do
            local ok,kind,id = pcall(GetActionInfo,slot)
            if ok and not app.isSecret(kind) and not app.isSecret(id) and kind == "flyout" and id then
                visit(id,slot,label,i)
            end
        end
    end
    for i,set in ipairs(map.sets) do
        scan("Set "..i.." left",set.L)
        scan("Set "..i.." right",set.R)
    end
    for i,slots in ipairs(map.extra) do scan("Extra "..i,slots) end
end

local function cameraIndex()
    local pad = app.ask(C_GamePad and C_GamePad.GetDeviceMappedState)
    for i = 1,pad and pad.stickCount or 0 do
        if app.ask(C_GamePad.StickIndexToConfigName,i-1) == "Camera" then return i end
    end
    return 2
end

local function configureKeys(h,withAxes)
    local n = 0
    for i,control in ipairs(controls) do
        if type(control[2]) ~= "number" or withAxes then
            for _,key in ipairs(app.Pad.allVariants(control[1])) do
                n = n+1
                h:SetAttribute("ap-axis-key-"..n,type(control[2]) == "number" and 1 or nil)
                h:SetAttribute("ap-key-"..n,key)
                h:SetAttribute("ap-button-"..n,"AstraPadWheelKey"..i)
            end
        end
    end
    h:SetAttribute("ap-nkeys",n)
    h:SetAttribute("ap-has-axis-keys",withAxes)
end

local dismissPending
local function dismiss()
    dismissPending = nil
    if not bar.header or not bar.header:GetAttribute("ap-wheel") then return end
    if InCombatLockdown() then
        dismissPending = true
        wheel.stop()
        return
    end
    SecureHandlerExecute(bar.header, [[self:RunAttribute("ap-close"); self:RunAttribute("xiv-apply")]])
end

-- Applying temporary axes can itself emit a device event. Recheck the
-- mapping only. The flyout spells and their action slots are unchanged.
local devicePending
local function refreshDevice()
    if not bar.enabled or not wheel.ready then return end
    if InCombatLockdown() then devicePending = true; return end
    devicePending = nil
    local h, index, value = bar.header, cameraIndex(), axisValue()
    local withAxes = value == 1 or (value == 0 and not not canEnable())
    local keysChanged = h:GetAttribute("ap-has-axis-keys") ~= withAxes or not h:GetAttribute("ap-nkeys")
    local moved = h:GetAttribute("ap-stick") ~= index
    if moved or keysChanged then
        dismiss()
        if moved then h:SetAttribute("ap-stick",index) end
        if keysChanged then configureKeys(h,withAxes) end
    end
end

local function configure()
    local h = bar.header
    if not wheel.ready then setup(h) end
    for i,name in ipairs({"GamepadPetActionFlyout","GamepadPetSpellFlyout","GamepadSpellFlyout"}) do
        local f = _G[name]
        -- Frame refs resolve in combat only for protected frames.
        if f and f.IsProtected and f:IsProtected() and not (f.IsForbidden and f:IsForbidden()) then
            h:SetFrameRef("ap-native-"..i,f)
        end
    end
    local active, source = h:GetAttribute("ap-wheel"), h:GetAttribute("ap-action")
    local stillHere
    local updated = {}
    eachGroup(function(id,slot)
        if id == active and slot == source then stillHere = true end
        if updated[id] then return end
        local ok,list = pcall(readGroup,id)
        if ok then updated[id] = list else bar.lastError = "Spell list: "..tostring(list) end
    end)
    if next(updated) and view.root and not wheel.frame then build() end
    if active then
        local before,after = lists[active],updated[active]
        for i = 1,8 do
            local a,b = before and before.slots[i],after and after.slots[i]
            if not stillHere or not after or (a and a.spell) ~= (b and b.spell) then dismiss(); break end
        end
    end
    for id in pairs(lists) do
        if not updated[id] then
            h:SetAttribute("ap-ready-"..id,nil)
            h:SetAttribute("ap-combat-ready-"..id,nil)
            for i = 1,8 do h:SetAttribute("ap-spell-"..id.."-"..i,nil) end
        end
    end
    for id,list in pairs(updated) do
        for i = 1,8 do
            local entry = list.slots[i]
            h:SetAttribute("ap-spell-"..id.."-"..i,entry and entry.spell)
        end
        h:SetAttribute("ap-ready-"..id,true)
        h:SetAttribute("ap-combat-ready-"..id,nil)
        local ok,err = pcall(wheel.prepareCombat,h,list)
        if not ok then bar.lastError = "Combat spell wheel: "..tostring(err) end
    end
    lists = updated
    refreshDevice()
end

local pending
function wheel.prepare()
    if not bar.enabled or not bar.header then return end
    if InCombatLockdown() then pending = true; return end
    pending = nil
    if not GetFlyoutInfo or not GetFlyoutSlotInfo or not GetActionInfo then return end
    local ok,err = pcall(configure)
    if not ok then bar.lastError = "Spell wheel: "..tostring(err) end
end

local function refreshLater()
    if not bar.enabled then return end
    pending = true
    bar.queueScan()
end

function wheel.flush()
    if pending then wheel.prepare() end
end

function wheel.disable()
    pending,devicePending = nil,nil
    dismiss()
    wheel.stop()
    syncAxes()
end

function wheel.yieldToNative()
    if wheel.frame and wheel.frame.EnableGamePadStick then wheel.frame:EnableGamePadStick(false) end
    dismiss()
    if owned then syncAxes() end
end

function wheel.report()
    local h = bar.header
    local state = wheel.ready and "ready" or "unavailable"
    if wheel.id then state = state.."  |  Last flyout "..wheel.id.."  "..wheel.last end
    if app.ClassWheels then app.ClassWheels.report() end
    app.say("Spell wheel  "..state)
    if h and wheel.ready then
        local mode = not wheel.owner and "Spell wheel idle" or wheel.axes and "Stick release enabled" or "Use Confirm"
        app.say(mode.."  |  Last input  "..(h:GetAttribute("ap-input") or "none"))
    end
    if bar.lastError then app.say(bar.lastError) end
    if not bar.enabled or InCombatLockdown() or not GetActionInfo then return end
    local found = false
    eachGroup(function(id,_,label,i)
        found = true
        local name = app.ask(GetFlyoutInfo,id) or ("Flyout "..id)
        app.say(label.."  "..app.Pad.keyName(app.Pad.SLOT_KEYS[i]).."  "..name..(lists[id] and "" or "  (unavailable)"))
    end)
    if not found then app.say("No spell groups on your crossbars. Assign the whole group from the spellbook.") end
end

for _,event in ipairs({"PLAYER_ENTERING_WORLD","SPELL_FLYOUT_UPDATE","SPELLS_CHANGED","PET_STABLE_UPDATE"}) do
    app.on(event,refreshLater)
end
app.on("PLAYER_REGEN_ENABLED",function()
    if dismissPending then dismiss() end
    if devicePending then refreshDevice() end
    if owned or wheel.owner then syncAxes() end
end)
-- The secure state driver closes the previous wheel on either combat
-- transition; the unlocked event must not dismiss a new combat wheel.
app.on("PLAYER_REGEN_DISABLED",function()
    if owned then syncAxes() end
end)
app.on("PLAYER_LEAVING_WORLD",dismiss)
app.on("GAME_PAD_DISCONNECTED",dismiss)
app.on("PLAYER_DEAD",dismiss)
app.on("PLAYER_LOGOUT",function()
    wheel.stop()
    if owned then syncAxes() end
end)
app.on("GAME_PAD_CONFIGS_CHANGED",refreshDevice)
app.on("GAME_PAD_CONNECTED",refreshDevice)
app.on("GAME_PAD_ACTIVE_CHANGED",refreshDevice)
