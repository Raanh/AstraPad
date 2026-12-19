-- Compact, read-only controller legend. No bindings, native frame hooks or
-- permanent CVar writes. Only redraw when the available actions change.
local _, app = ...
local pad, bar, nav = app.Pad, app.Crossbar, app.PartyNav
local guide = {}
app.Guide = guide

local LEGEND = "GamepadShowPersistentInputLegend"
local WIDTH, HEIGHT, STEP = 282, 106, 22
local driver = CreateFrame("Frame", nil, UIParent)
driver:Hide()

local function nativeSetting()
    return app.ask(C_CVar and C_CVar.GetCVar or GetCVar, LEGEND)
end

local function release()
    if not guide.owned then return end
    if C_CVar and type(C_CVar.RemoveTempCVar) == "function" then
        local ok, changed = pcall(C_CVar.RemoveTempCVar, LEGEND)
        if ok and changed ~= false then guide.owned = nil end
    end
end

local function suppress()
    local value = nativeSetting()
    if value == "0" or value == 0 then return true end
    if value ~= "1" and value ~= 1 then return false end
    if not C_CVar or type(C_CVar.SetTempCVar) ~= "function"
        or type(C_CVar.RemoveTempCVar) ~= "function" then return false end
    local ok, changed = pcall(C_CVar.SetTempCVar, LEGEND, "0")
    if not ok or changed == false then return false end
    guide.owned = true
    value = nativeSetting()
    return value == "0" or value == 0
end

local function text(parent, size, r, g, b)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(app.FONT_BODY, size, "")
    fs:SetTextColor(r, g, b)
    fs:SetShadowColor(0, 0, 0, 1)
    fs:SetShadowOffset(1, -1)
    fs:SetWordWrap(false)
    return fs
end

local function decorate(f)
    local function strip(x, y, w, h, r, g, b, a)
        local t = f:CreateTexture(nil, "BACKGROUND")
        t:SetPoint("TOPLEFT", f, "TOPLEFT", x, -y)
        t:SetSize(w, h)
        t:SetColorTexture(r, g, b, a or 1)
        return t
    end
    local function rim(offset, size, r, g, b)
        local w, h = WIDTH-2*offset, HEIGHT-2*offset
        strip(offset, offset, w, size, r,g,b)
        strip(offset, HEIGHT-offset-size, w, size, r,g,b)
        strip(offset, offset, size, h, r,g,b)
        strip(WIDTH-offset-size, offset, size, h, r,g,b)
    end
    strip(0,0,WIDTH,HEIGHT,.04,.025,.02,.78)
    rim(0,1,.13,.076,.04)
    rim(1,2,.41,.26,.14)
    rim(3,.6,.70,.49,.25)
    for _,x in ipairs({2,WIDTH-2}) do
        for _,y in ipairs({2,HEIGHT-2}) do
            for i,size in ipairs({6,4,2}) do
                local c = ({.23,.57,.97})[i]
                local t = strip(x-size/2,y-size/2,size,size,c,c*.72,c*.41)
                if t.SetRotation then t:SetRotation(math.pi/4) end
            end
        end
    end
end

local function build()
    local f = CreateFrame("Frame", "AstraPadGamepadGuide", UIParent)
    f:SetFrameStrata("LOW")
    f:SetSize(WIDTH, HEIGHT)
    f:EnableMouse(false)
    f:Hide()
    decorate(f)
    guide.frame, guide.cells = f, {}
    for i=1,8 do
        local cell = {keys=text(f,11.5,.96,.94,.87), title=text(f,12.5,1,.82,.22)}
        local x = i%2==1 and 13 or 149
        local y = -20 - STEP*math.floor((i-1)/2)
        cell.keys:SetPoint("LEFT",f,"TOPLEFT",x,y)
        cell.title:SetPoint("LEFT",cell.keys,"RIGHT",5,0)
        cell.title:SetJustifyH("LEFT")
        guide.cells[i] = cell
    end
end

-- Use AstraPad's own texture cells. Paired directions mean either button.
-- Chords use an explicit plus sign, so a held modifier is unambiguous.
local function glyphs(style)
    local cross = app.CrossbarView.CROSS
    local face = cross.face[style] or cross.face.Letters
    local function icon(box)
        return ("|T%s:15:15:0:0:512:512:%d:%d:%d:%d|t"):format(
            app.CrossbarView.TEXTURES..cross.file, unpack(box))
    end
    local k = {}
    for i,key in ipairs({"up","left","right","down"}) do k[key] = icon(cross.dpad[i]) end
    for i,key in ipairs({"y","x","b","a"}) do k[key] = icon(face[i]) end
    for name,key in pairs({lb="PADLSHOULDER",rb="PADRSHOULDER",lt="PADLTRIGGER",rt="PADRTRIGGER",
        back="PADBACK",start="PADFORWARD",ls="PADLSTICK",rs="PADRSTICK"}) do
        k[name] = pad.keyName(key,style)
    end
    k.ud, k.lr = k.up..k.down, k.left..k.right
    k.triggers, k.shoulders = k.lt.."/"..k.rt, k.lb.."+"..k.rb
    return k
end

local function cell(index, keys, title, wide)
    local c = guide.cells[index]
    c.keys:SetShown(keys ~= nil)
    c.title:SetShown(keys ~= nil)
    if not keys then return end
    c.keys:SetText(keys)
    c.title:SetText(title)
    c.title:SetFont(app.FONT_BODY,12.5,"")
    local room = (wide and WIDTH-26 or 119) - c.keys:GetStringWidth() - 5
    local w = c.title:GetStringWidth()
    if w > room and w > 0 then
        c.title:SetFont(app.FONT_BODY,math.max(9,12.5*room/w),"")
    end
end

local function row(i, key, title, other, label)
    cell(2*i-1,key,title,not other)
    cell(2*i,other,label)
end

local function route(tag)
    local set, side = bar.route(tag)
    if set == "X" then return "Extra "..side end
    return "Set "..set.." "..(side=="L" and "left" or "right")
end

local function swapped()
    return app.ask(GetCVarBool, "GamepadSwapFriendlyTargetActions")
end

local function shortcut(key, label)
    local header = bar.header
    for i=1, header:GetAttribute("xiv-nlayer") or 0 do
        if header:GetAttribute("xiv-layer-key-"..i) == key then
            local cmd = header:GetAttribute("xiv-layer-cmd-"..i)
            if cmd == "TOGGLEQUESTLOG" then return "Quest map" end
            if not cmd and header:GetAttribute("xiv-layer-click-"..i) == "AstraPadShortcutIdle" then
                return "Unbound"
            end
            break
        end
    end
    return label
end

local function paint(mode, k, selected, confirm, fight)
    if mode == "spellWheel" then
        row(1,"Right stick","Point at a spell")
        if app.SpellWheel.axes then
            row(2,"Release stick","Cast selection")
        else
            row(2,k.a,"Cast selection")
        end
        row(3,k.lr,"Cycle spells")
        row(4,k.b,"Cancel",app.SpellWheel.axes and k.a or nil,"Confirm")
    elseif mode == "friendly" then
        row(1,k.lb.."+"..k.ud,"Target party member")
        if selected then
            row(2,k.lb.."+"..k.right,"Confirm soft target")
        else
            row(2,k.ud,"Release "..k.lb.." for soft target")
        end
        row(3,k.lb.."+"..k.left,"Previous target")
        if (selected and confirm) or not swapped() then
            row(4,k.lb.."+"..k.a,"Target yourself",k.rb,"Shortcuts")
        else
            row(4,k.shoulders,"Shortcuts")
        end
    elseif mode == "nativeFriendly" then
        if swapped() then
            row(1,k.rb,"Hold for shortcuts")
            row(2,k.lb,"Friendly targeting")
        else
            row(1,k.a,"Target yourself",k.y,"Mark target")
            row(2,k.b,"Assist",k.rb,"Shortcuts")
        end
        row(3,k.triggers,"Actions",k.start,"Menu")
        row(4,k.ls,"Auto-run",k.rs,"Ping / menu")
    elseif mode == "book" then
        row(1,k.x,"Assign highlighted spell")
        row(2,k.y,"Move or swap slots")
        row(3,k.triggers,"Hold to choose a slot")
        row(4,k.b,"Back")
    elseif mode == "sets" then
        row(1,k.y,"Set 1",k.up,"Set 5")
        row(2,k.b,"Set 2",k.right,"Set 6")
        row(3,k.a,"Set 3",k.down,"Set 7")
        row(4,k.x,"Set 4",k.left,"Set 8")
    elseif mode == "shortcuts" then
        row(1,k.b,"Bags",k.x,"Quest map")
        row(2,k.up,shortcut("PADDUP","Quest tracker"),k.down,shortcut("PADDDOWN","Chat"))
        row(3,k.y,shortcut("PAD4","Buffs"),k.a,shortcut("PAD1","Focus target"))
        row(4,k.lr,shortcut("PADDLEFT","Action page"),"Right stick","Tilt to zoom")
    elseif mode == "trigger" or mode == "extra" then
        row(1,"2x "..k.lt,route("wxl"),"2x "..k.rt,route("wxr"))
        row(2,k.lt.."→"..k.rt,route("lr"),k.rt.."→"..k.lt,route("rl"))
        row(3,k.lb,"Prev enemy",k.rb,"Next enemy")
        if not fight and app.setting("xhbEdit") and not app.setting("xhbLock") then
            row(4,k.rs,"Extra action",k.back,"Edit slots")
        else
            row(4,k.rs,"Extra action")
        end
    else
        local party = mode == "party" or mode == "preview"
        if party then
            row(1,k.ud,mode=="preview" and "Preview" or "Soft target",k.lr,"Enemies")
        elseif swapped() then
            row(1,k.lr,"Enemies",k.start,"Menu")
        else
            row(1,k.lr,"Enemies",k.lb.."+"..k.a,"Target self")
        end
        row(2,k.lb,mode=="party" and "Party targets" or "Friendly",k.rb,"Enemy / hold sets")
        row(3,k.triggers,"Actions",k.shoulders,"Shortcuts")
        if selected and mode=="party" then
            row(4,confirm and k.a or k.lb.."+"..k.right,"Confirm",k.b,"Clear")
        elseif selected then
            row(4,k.b,"Clear preview")
        else
            row(4,k.ls,"Auto-run",k.rs,"Ping / menu")
        end
    end
end

local function showing(f)
    return f and f.IsShown and f:IsShown()
end

local function context()
    local h = bar.header
    if not bar.enabled or not h or app.Options.open or app.CrossbarEdit.active
        or showing(GameMenuFrame) or showing(GamepadRadial) or showing(GamepadHudMode)
        or showing(SettingsPanel) then return end
    if app.SpellWheel and app.SpellWheel.owner then return "spellWheel" end
    if not InCombatLockdown() then
        if app.Binds.observedBook and app.CrossbarEdit.bookReady() then return "book" end
        if h:GetAttribute("xiv-window")==1 or app.Binds.observedFocus then return end
    end
    local mode = h:GetAttribute("xiv-mode")
    if mode == "PICK" then return h:GetAttribute("xiv-layer-on")==1 and "shortcuts" or "sets" end
    if mode and mode ~= "none" then return (mode=="L" or mode=="R") and "trigger" or "extra" end
    if app.PartyList.testing then return InCombatLockdown() and "solo" or "preview" end
    local party = IsInGroup() and not IsInRaid() and nav.header and nav.header:GetAttribute("xiv-enabled")
    local index = h:GetAttribute("xiv-l1-index")
    if index and index > 0 then
        local state = app.ask(C_GamePad and C_GamePad.GetDeviceMappedState)
        if state and state.buttons and state.buttons[index] then
            return party and "friendly" or "nativeFriendly"
        end
    end
    return party and "party" or "solo"
end

local function position(f)
    local scale = app.Layout.unit()
    local x,y = 10,guide.fallback and 125 or 10
    local list = app.PartyList
    if (list.testing or (IsInGroup() and not IsInRaid())) and list.holder then
        local left,bottom,w,h = app.Options.rect("party")
        left = left + app.setting("partyX")
        local top = app.Layout.SCREEN - bottom - app.setting("partyY") - h
        if left < x+WIDTH+6 and top < y+HEIGHT+6 and top+h > y then
            y = top+h+8
        end
    end
    f:SetScale(scale)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT",UIParent,"TOPLEFT",x,-y)
end

function guide.update()
    if not driver:IsShown() then return end
    local mode = context()
    if not mode then
        if guide.mode then guide.frame:Hide() guide.mode = nil end
        return
    end
    local selected = nav.header and nav.header:GetAttribute("xiv-pick") ~= nil
    local style, confirm, fight = pad.style(), app.setting("navConfirm"), InCombatLockdown()
    local axes = mode == "spellWheel" and app.SpellWheel.axes or false
    if not guide.dirty and mode == guide.mode and selected == guide.selected and style == guide.style and axes == guide.axes
        and confirm == guide.confirm and fight == guide.fight then return end
    if not guide.frame then build() end
    if style ~= guide.style then guide.keys = glyphs(style) end
    guide.mode, guide.selected, guide.style, guide.confirm, guide.fight = mode, selected, style, confirm, fight
    guide.axes = axes
    guide.dirty = nil
    paint(mode, guide.keys, selected, confirm, fight)
    position(guide.frame)
    guide.frame:Show()
end

local function invalidate()
    guide.dirty = true
    guide.update()
end

local function stop()
    driver:Hide()
    if guide.frame then guide.frame:Hide() end
    guide.mode = nil
end

function guide.refresh()
    if InCombatLockdown() then guide.pending = true return end
    guide.pending = nil
    local mode = app.setting("guideMode")
    if mode == "native" or not bar.enabled then
        stop()
        release()
        guide.fallback = nil
        return
    end
    guide.fallback = not suppress()
    if mode == "off" then return stop() end
    driver:Show()
    invalidate()
end

function guide.status()
    local mode = app.setting("guideMode")
    if mode == "native" then return "WoW" end
    local name = mode == "off" and "Off" or "AstraPad"
    if guide.fallback then return name.." (WoW legend setting unavailable)" end
    return name
end

-- LB stays native. Sample its held state without taking ownership of it.
local elapsed = 0
driver:SetScript("OnUpdate",function(_,dt)
    elapsed = elapsed + dt
    if elapsed < .10 then return end
    elapsed = 0
    guide.update()
end)
bar.onChange(guide.update)
app.on("PLAYER_LOGIN",guide.refresh)
app.on("PLAYER_ENTERING_WORLD",guide.refresh)
app.on("PLAYER_REGEN_ENABLED",function() if guide.pending then guide.refresh() end end)
app.on("UI_SCALE_CHANGED",invalidate)
app.on("DISPLAY_SIZE_CHANGED",invalidate)
app.on("GROUP_ROSTER_UPDATE",invalidate)
app.on("PLAYER_LEAVING_WORLD",stop)
app.on("PLAYER_LOGOUT",function()
    stop()
    if not InCombatLockdown() then release() end
end)
