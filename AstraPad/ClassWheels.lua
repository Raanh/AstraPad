-- WoW owns the class wheels, controller bindings and every action in them.
-- Our badges only display the native shortcuts. No native script hooks.
local _, app = ...
local view, bar = app.CrossbarView, app.Crossbar
local wheels = {status="Waiting for class actions"}
app.ClassWheels = wheels
-- Flyout bindings count as core bindings even while they own the stick.
-- Check the actual popup, including when our optional positioning is off.
local function visible(f)
    return f and f.IsShown and not (f.IsForbidden and f:IsForbidden()) and f:IsShown()
end

function wheels.current()
    if visible(GamepadPetActionFlyout) then return GamepadPetActionFlyout,"Pet commands" end
    if visible(GamepadPetSpellFlyout) then return GamepadPetSpellFlyout,"Pet abilities" end
    if visible(GamepadSpellFlyout) then return GamepadSpellFlyout,"Class spells" end
end

local art = app.MEDIA.."Textures\\Menu\\"
local sides = {
    {key="LeftClassAction", bank="mainL", sign=-1, chord="{PADLSHOULDER}+{PADLTRIGGER}"},
    {key="RightClassAction", bank="mainR", sign=1, chord="{PADRSHOULDER}+{PADRTRIGGER}"},
}
-- Cells of the 4 by 2 sheet in artwork/ClassGlyphs.swift, left then right.
local classSlots = {
    WARLOCK={1,2}, -- demonic claw, fel flame
    HUNTER={3,4},  -- beast tracks, arrow
    DRUID={5}, PALADIN={6}, WARRIOR={[2]=7},
}

local function makeBadge(side)
    local f = CreateFrame("Frame",nil,view.main)
    f:EnableMouse(false)
    f.skin,f.filled = {},true
    f.edge = f:CreateTexture(nil,"BACKGROUND")
    f.edge:SetPoint("CENTER")
    -- stockRing masks the tile. The inset artwork keeps its own sheet coordinates.
    f.icon = f:CreateTexture(nil,"BORDER")
    f.icon:SetAllPoints()
    f.glyph = f:CreateTexture(nil,"ARTWORK")
    f.glyph:SetTexture(art.."ClassGlyphs")
    f.glyph:SetPoint("CENTER")
    f.glyph:SetSnapToPixelGrid(false)
    f.glyph:SetTexelSnappingBias(0)
    f.gloss = view.draw.art(f,"ARTWORK",view.FRAME,view.FRAME.frame,1)
    f.gloss:SetAllPoints()
    f.mask = f:CreateMaskTexture()
    f.mask:SetTexture(view.MASK,"CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")
    f.mask:SetAllPoints()
    f.hint = f:CreateFontString(nil,"OVERLAY")
    local edge = side.sign < 0 and "RIGHT" or "LEFT"
    f.hint:SetPoint(edge,f,side.sign < 0 and "LEFT" or "RIGHT",side.sign*2,0)
    f.hint:SetShadowColor(0,0,0,1)
    f.hint:SetShadowOffset(1,-1)
    side.badge = f
    return f
end

local function styleBadge(f,cell,key,size)
    if f.cell ~= cell then
        local u,v = ((cell-1)%4)/4,math.floor((cell-1)/4)/2
        f.glyph:SetTexCoord(u,u+.25,v,v+.5)
        f.cell = cell
    end
    if f.look ~= key or f.size ~= size then
        f:SetSize(size,size)
        f.edge:SetSize(size+2,size+2)
        f.glyph:SetSize(size*.9,size*.9)
        if f.look == "xiv" then f.icon:RemoveMaskTexture(f.mask) end
        view.draw.stockRing(f,key,size)
        if key == "xiv" then f.icon:AddMaskTexture(f.mask) end
        f.edge:SetShown(not f.skin.native and key ~= "xiv")
        f.gloss:SetShown(key == "xiv")
        f.look,f.size = key,size
    end
    if key == "xiv" then
        f.icon:SetColorTexture(.025,.055,.085,.96)
        f.hint:SetTextColor(unpack(view.LABEL_COLOR))
    else
        app.Theme.solid(f.edge,app.Theme.edge())
        app.Theme.solid(f.icon,app.Theme.background())
        f.hint:SetTextColor(app.Theme.accent())
    end
end

-- Keep the badges between the double-tap banks when there is room. For
-- compact layouts put each badge above its own bank, clear of the slots.
local function showBadge(side,cell,g,top,mode,clearY)
    local f = side.badge or makeBadge(side)
    local size = math.max(24,math.min(40,g.size*.8))
    styleBadge(f,cell,g.skinKey,size)
    f.hint:SetFont(app.Theme.font(app.FONT_BODY),size*.37,"OUTLINE")
    f.hint:SetText(app.Pad.prompt(side.chord))
    local labels = app.setting("xhbGuide")
    f.hint:SetShown(labels)
    local width = size + (labels and f.hint:GetStringWidth()+2 or 0)
    local half = g.line and g.stripWidth+(g.stripGap+3)/2 or g.topWidth/2
    local room = g.middle - g.topL[1] - half*g.grown
    local fit = math.min(1,(room-5)/width,g.mainTop/size)
    local x,y,k = g[side.bank][1],clearY+size/2+3,1
    if top and not app.setting("xhbWXSeparate") and fit >= .75 then
        k = fit
        x,y = g.middle + side.sign*(size*k/2+2), -g.topY
    end
    f:SetScale(k)
    f:ClearAllPoints()
    f:SetPoint("CENTER",view.main,"TOPLEFT",x/k,y/k)
    f:SetShown(mode ~= "PICK" and not app.CrossbarEdit.active and not (app.setting("xhbHelp") and mode ~= "none"))
end

-- The native flyouts have a fixed 200-unit diameter. A detached row only
-- raises the wheel when it actually intersects that wheel's screen area.
local function position(side,g,top,scale,left,upper)
    local radius, gap = 100, 8
    local width,height = UIParent:GetWidth(),UIParent:GetHeight()
    local x = math.max(radius+gap,math.min(width-radius-gap,left+g[side.bank][1]*scale))
    local main = upper-g.mainTop*scale
    local high = main + g.diamondH*(g.grown-1)*scale/2
    if top and not app.setting("xhbWXSeparate") then
        high = upper+g.topHeight*(g.grown-1)*scale/2
    elseif app.setting("xhbWXSeparate") then
        for key,holder in pairs(view.tops) do
            local row = view.groups["top"..key]
            if row:IsShown() then
                local cx,cy = holder:GetCenter()
                if cx and cy then
                    local k = holder:GetEffectiveScale()/UIParent:GetEffectiveScale()
                    local half = g.line and g.stripWidth+(g.stripGap+3)/2 or g.topWidth/2
                    local h = g.topHeight*g.grown*k/2
                    if math.abs(cx*k-x) < half*g.grown*k+radius+gap and cy*k-h < high+2*radius+2*gap then
                        high = math.max(high,cy*k+h)
                    end
                end
            end
        end
    end
    local y = high+gap+radius
    -- A hotbar deliberately parked at the top leaves more room below it.
    if y+radius+gap > height then
        local below = main-g.diamondH*(1+g.grown)*scale/2-radius-gap
        if below >= radius+gap then y = below end
    end
    return math.floor(x+.5),math.floor(math.max(radius+gap,math.min(height-radius-gap,y))+.5), (high-upper)/scale
end

-- On every press Blizzard resets the class button's anchor, then takes
-- its center for the popup. Constrain that center without touching the
-- anchor, the popup or the shared gamepad bar. Both end up under UIParent.
local function restore(side)
    if not side.saved or InCombatLockdown() then return end
    local button,saved = side.button,side.saved
    button:SetClampedToScreen(saved.enabled)
    button:SetClampRectInsets(unpack(saved.insets))
    side.button,side.saved,side.bounds = nil,nil,nil
end

local function positionButton(side,button,x,y)
    if InCombatLockdown() then return end
    if side.button and side.button ~= button then restore(side) end
    if not button.GetClampRectInsets or not button.IsClampedToScreen
        or not button.SetClampRectInsets or not button.SetClampedToScreen then return false end
    local w,h = UIParent:GetWidth(),UIParent:GetHeight()
    local last = side.bounds
    if last and last.x==x and last.y==y and last.w==w and last.h==h then return true end
    local bw,bh = button:GetWidth(),button:GetHeight()
    if bw <= 0 or bh <= 0 then return false end
    if not side.saved then
        local insets = {button:GetClampRectInsets()}
        if #insets ~= 4 then return false end
        side.saved = {enabled=button:IsClampedToScreen() and true or false,insets=insets}
        side.button = button
    end
    -- The left and bottom insets have the opposite sign. One unit of
    -- slack on each edge accommodates pixel rounding at fractional scales.
    local dx,dy = bw/2+1,bh/2+1
    button:SetClampRectInsets(dx-x,w-x-dx,h-y-dy,dy-y)
    button:SetClampedToScreen(true)
    side.bounds = {x=x,y=y,w=w,h=h}
    return true
end

local function refresh()
    local on = bar.enabled and app.setting("xhbClassWheels")
    local root,g = view.root,view.geo
    local page = GamepadMainActionBarFrame and GamepadMainActionBarFrame.PageUnit
    local class = app.ask(UnitClassBase,"player")
    if not class and UnitClass then class = select(2,UnitClass("player")) end
    local slots = classSlots[class]
    local active = on and root and g and slots and page
    local left,upper,scale,mode
    if active then
        left,upper = root:GetLeft(),root:GetTop()
        if not left or not upper then return end
        scale = root:GetEffectiveScale()/UIParent:GetEffectiveScale()
        mode = bar.state().mode
    end
    local moved,unavailable = 0,false
    for i,side in ipairs(sides) do
        local button = active and slots[i] and page[side.key]
        if button and not (button.IsForbidden and button:IsForbidden()) then
            local top = view.groups[i==1 and "topL" or "topR"]:IsShown()
            local x,y,clearY = position(side,g,top,scale,left*scale,upper*scale)
            if positionButton(side,button,x,y) == false then unavailable = true end
            if side.bounds then moved = moved+1 end
            if button:IsShown() then
                showBadge(side,slots[i],g,top,mode,clearY)
            elseif side.badge then side.badge:Hide() end
        else
            if side.badge then side.badge:Hide() end
            restore(side)
        end
    end
    wheels.status = not on and "WoW default" or not slots and "No class wheel"
        or unavailable and "Icons only, native placement unavailable"
        or moved>0 and "AstraPad icons, native controls"
        or "Waiting for native shortcuts"
end

function wheels.refresh()
    local ok,err = pcall(refresh)
    if not ok then
        wheels.status = "Class wheel layout unavailable"
        bar.lastError = "Class wheels: "..tostring(err)
    end
end

local queued
local function queue()
    if queued or not bar.enabled then return end
    queued = true
    C_Timer.After(0,function()
        queued = nil
        wheels.refresh()
    end)
end

-- Defer until WoW has updated its own buttons after changing pets or forms.
for _,event in ipairs({"PLAYER_ENTERING_WORLD","UNIT_PET","PET_BAR_UPDATE","SPELL_FLYOUT_UPDATE",
        "LEARNED_SPELL_IN_SKILL_LINE","UPDATE_SHAPESHIFT_FORMS","DISPLAY_SIZE_CHANGED","UI_SCALE_CHANGED"}) do
    app.on(event,queue)
end
app.on("PLAYER_REGEN_ENABLED",wheels.refresh)

-- Read-only observations from the existing 50 ms bindings watcher.
-- Record one summary in memory. Never call or replace the game's handlers.
local observed,last
local function sample(popup)
    local pad = app.ask(C_GamePad and C_GamePad.GetDeviceMappedState)
    if pad and pad.sticks then
        for i = 1,pad.stickCount or 0 do
            if app.ask(C_GamePad.StickIndexToConfigName,i-1) == "Camera" then
                local s = pad.sticks[i]
                if s and not app.isSecret(s.x) and not app.isSecret(s.y) then
                    local magnitude = math.sqrt(s.x*s.x+s.y*s.y)
                    last.peak = math.max(last.peak or 0,magnitude)
                    if magnitude==0 then last.centered=true end
                end
                break
            end
        end
    end
    local right = inputBindingAxisListener and inputBindingAxisListener.right
    if right and not app.isSecret(right.waitForCentering) then
        last.waiting = right.waitForCentering and true or false
    end
    if visible(popup.SelectionIndicator) then last.indicator=true end
end

function wheels.observe()
    local popup,name = wheels.current()
    if not popup then observed=nil; return end
    local spell = app.SpellWheel
    if spell and spell.owner and not InCombatLockdown() then spell.yieldToNative() end
    if observed ~= popup then
        observed=popup
        last={name=name,axis=app.ask(C_CVar and C_CVar.GetCVar or GetCVar,"GamePadStickAxisButtons")}
    end
    if not last.failed then
        local ok = pcall(sample,popup)
        if not ok then last.failed=true end
    end
end

function wheels.report()
    if not last then return app.say("No native wheel seen this session.") end
    local input = last.peak and ("Stick peak "..math.floor(last.peak*100+.5).."%") or "Stick unavailable"
    local status = last.indicator and "highlight seen" or last.waiting and "waiting for stick center"
        or last.centered and "centered, no highlight" or "no highlight"
    app.say(last.name.."  |  "..input.."  |  "..status.."  |  Axis buttons "..tostring(last.axis or "?"))
end
