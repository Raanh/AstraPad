-- The controller view owns no settings, bindings or secure frames. Statically
-- placed artwork and live labels are kept separate for every controller family.
local _, app = ...
local opts, pad = app.Options, app.Pad
local compass = {}
app.Compass = compass

local W, H = 1672, 940
local CX, CY, SIZE = 417, 388, 768
local VISIBLE, PITCH, LIST_X, FIRST_Y = 7, 69, 1214, 130
local IVORY, GOLD, MUTED = {1,.923,.80}, {1,.82,.39}, {.84,.82,.78}
local path = app.MEDIA.."Textures\\Menu\\"
local art = {}
for _, name in ipairs({"Wheel","Medals","Light","Veil","Glyphs","Details"}) do
    art[name] = path..name
end
compass.art = art

local function place(region,parent,x,y)
    region:SetPoint("CENTER",parent,"TOPLEFT",x,-y)
end

local function picture(f, file, x,y,w,h, layer, sub)
    local t = f:CreateTexture(nil,layer or "ARTWORK",nil,sub or 0)
    t:SetTexture(art[file])
    t:SetSize(w,h)
    place(t,f,x,y)
    return t
end

local function glyph(f,cell,x,y,size,layer)
    local t = picture(f,"Glyphs",x,y,size,size,layer,1)
    local u,v = (cell-1)%4/4, math.floor((cell-1)/4)/2
    t:SetTexCoord(u,u+.25,v,v+.5)
    return t
end

local function label(f,x,y,width,size,text,align,color)
    local s = f:CreateFontString(nil,"OVERLAY")
    place(s,f,x,y)
    s:SetJustifyH(align or "CENTER")
    s:SetWordWrap(false)
    s:SetFont(app.FONT_BODY,size,"")
    s:SetTextColor(unpack(color or IVORY))
    s:SetShadowColor(.025,.01,.005,1)
    s:SetShadowOffset(1.7,-2.2)
    s:SetWidth(width)
    s:SetText(text or "")
    return s
end

-- Measure unwrapped text. Long option names, including the expanded trigger
-- names, must never displace their value or hit area.
local function fit(s,text,width,size)
    if s:GetText()==text then return end
    s:SetWidth(0)
    s:SetFont(app.FONT_BODY,size,"")
    s:SetText(text)
    local length = s:GetStringWidth()
    if length>width then s:SetFont(app.FONT_BODY,math.max(1,math.floor(size*width/length)),"") end
    s:SetWidth(width)
end

local function scroll(_,delta)
    opts.input(delta>0 and "up" or "down")
end
local function button(f,x,y,w,h,action)
    local b = CreateFrame("Button",nil,f)
    b:SetSize(w,h)
    if x then place(b,f,x,y) end
    b:RegisterForClicks("LeftButtonUp")
    b:SetScript("OnClick",action)
    b:EnableMouseWheel(true)
    b:SetScript("OnMouseWheel",scroll)
    return b
end

-- Rotate the light's sampling rectangle about the axle. The empty corners
-- of Light.tga keep the full wheel and all lettering stationary.
local function focusLight(t,angle)
    local c,s = math.cos(angle)/2,math.sin(angle)/2
    t:SetTexCoord(.5-c-s,.5+s-c, .5-c+s,.5+s+c, .5+c-s,.5-s-c, .5+c+s,.5-s+c)
end
local function wheel(ui,f)
    picture(f,"Wheel",CX,CY,SIZE,SIZE,"BORDER")
    ui.light = picture(f,"Light",CX,CY,SIZE,SIZE)
    glyph(f,7,CX,CY-53,71)
    label(f,CX,CY,223,42,"AstraPad",nil,GOLD)
    glyph(f,6,CX,CY+57,103)
    for i,page in ipairs(opts.pages) do
        local angle = (i-1)*2*math.pi/#opts.pages
        -- Shift the southern buttons inward to clear the compass rim.
        local lower = i==3 or i==4
        local radius = lower and 197 or 239
        local x = CX+radius*math.sin(angle)
        local y = CY-radius*math.cos(angle)-(i==1 and 0 or lower and 1 or 10)
        local b = button(f,x,y+17,174,166,function() opts.tab(i) end)
        b.angle = angle
        b.medal = picture(b,"Medals",87,66,144,144,"BACKGROUND")
        local hover = picture(b,"Medals",87,66,144,144,"BORDER")
        hover:SetTexCoord(.5,1,0,1)
        hover:SetAlpha(.50)
        hover:Hide()
        b:SetScript("OnEnter",function() if not b.active then hover:Show() end end)
        b:SetScript("OnLeave",function() hover:Hide() end)
        b.hover = hover
        glyph(b,i,87,66,99)
        if i==2 then
            b.left = label(b,65,65,24,16)
            b.right = label(b,109,65,24,16)
        end
        local inset = lower and 14*math.sin(angle) or 0
        b.text = label(b,87-inset,lower and 142 or 145,168,32,page.title)
        ui.tabs[i] = b
    end
end

local function rowButton(f,i)
    local b = button(f,nil,nil,816,PITCH,function() opts.select(i,"accept") end)
    b.glow = picture(b,"Details",389,35,800,71,"BACKGROUND")
    b.glow:SetTexCoord(0,1,.5,.75)
    local hover = picture(b,"Details",389,35,800,71,"HIGHLIGHT")
    hover:SetTexCoord(0,1,.5,.75)
    hover:SetAlpha(.40)
    local rule = picture(b,"Details",408,PITCH,810,20,"BORDER")
    rule:SetTexCoord(0,1,.75,.875)
    b.marker = glyph(b,7,28,34,41)
    b.name = label(b,292,34,458,36,"","LEFT")
    b.value = label(b,671,34,198,36)
    local function step(x,dir)
        local key = button(b,x,34,49,60,function() opts.select(i,dir>0 and "right" or "left") end)
        local arrow = glyph(key,8,24,30,30)
        if dir>0 then arrow:SetTexCoord(1,.75,.5,1) end
        return key
    end
    b.minus = step(543,-1)
    b.plus = step(799,1)
    return b
end
local function more(ui,f,down)
    local b = button(f,LIST_X,down and 622 or 50,170,54,function()
        opts.select(down and ui.first+VISIBLE or ui.first-1)
    end)
    local t = glyph(b,8,85,27,26)
    -- The triangle in the last atlas cell points left.
    if down then t:SetTexCoord(1,.5, .75,.5, 1,1, .75,1)
    else t:SetTexCoord(.75,1, 1,1, .75,.5, 1,.5) end
    return b
end

local function footer(ui,f)
    local line = picture(f,"Details",836,813,1480,26)
    line:SetTexCoord(0,1,.875,1)
    glyph(f,7,836,813,40)
    local foot = {}
    ui.foot = foot
    local function bumper(x,action)
        local b = button(f,x,870,84,66,function() opts.input(action) end)
        local t = picture(b,"Details",42,33,83,53)
        t:SetTexCoord(0,.25,0,.25)
        b.text = label(b,42,33,58,26)
        return b
    end
    foot.left,foot.right = bumper(339,"prev"),bumper(425,"next")
    label(f,524,870,105,34,"Tabs")
    local cross = picture(f,"Details",699,870,61,61)
    cross:SetTexCoord(.75,1,0,.25)
    label(f,817,870,147,34,"Adjust")
    local function face(x,action)
        local b = button(f,x,870,230,74,function() opts.input(action) end)
        b.cap = picture(b,"Details",39,37,62,62,"BACKGROUND")
        b.symbol = b:CreateTexture(nil,"ARTWORK")
        b.symbol:SetSize(34,34)
        place(b.symbol,b,39,37)
        b.text = label(b,39,36,39,32)
        b.caption = label(b,153,37,144,34,"","LEFT")
        return b
    end
    foot.accept,foot.back = face(1090,"accept"),face(1350,"cancel")
end

local function drawFooter(ui,style)
    local foot = ui.foot
    foot.left.text:SetText(pad.keyName("PADLSHOULDER",style))
    foot.right.text:SetText(pad.keyName("PADRSHOULDER",style))
    local function face(b,slot,key,caption)
        local symbol = style=="Shapes" or style=="Generic"
        if symbol then
            local view = app.CrossbarView
            local uv = view.CROSS.face[style][slot]
            b.cap:SetTexCoord(0,.25,.25,.5)
            b.symbol:SetTexture(view.TEXTURES..view.CROSS.file)
            b.symbol:SetTexCoord(uv[1]/512,uv[2]/512,uv[3]/512,uv[4]/512)
        elseif style=="Nintendo" then
            b.cap:SetTexCoord(0,.25,.25,.5)
        elseif key=="PAD1" then
            b.cap:SetTexCoord(.25,.5,0,.25)
        else
            b.cap:SetTexCoord(.5,.75,0,.25)
        end
        b.symbol:SetShown(symbol)
        b.text:SetShown(not symbol)
        b.text:SetText(pad.keyName(key,style))
        b.caption:SetText(caption)
    end
    face(foot.accept,4,"PAD1","Select")
    face(foot.back,3,"PAD2",opts.confirm and "Cancel" or opts.onBack and "Back" or "Close")
end

function compass.build(ui)
    local f = CreateFrame("Frame","AstraPadOptions",UIParent)
    ui.menu = f
    f:Hide()
    f:SetFrameStrata("DIALOG")
    f:SetSize(W,H)
    f:EnableMouse(true)
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel",scroll)
    -- Keep both the backdrop and the mouse area inside the menu.
    local backing = f:CreateTexture(nil,"BACKGROUND",nil,-1)
    backing:SetColorTexture(.025,.037,.065,.69)
    backing:SetAllPoints(f)
    local veil = f:CreateTexture(nil,"BACKGROUND")
    veil:SetTexture(art.Veil)
    veil:SetAllPoints(f)
    for _,y in ipairs({1,H-1}) do
        local edge = picture(f,"Details",W/2,y,W,14,"BORDER")
        edge:SetTexCoord(0,1,.75,.875)
    end
    wheel(ui,f)
    local count=0
    for _,page in ipairs(opts.pages) do count=math.max(count,#page) end
    for i=1,count do ui.rows[i]=rowButton(f,i) end
    ui.up,ui.down = more(ui,f,false),more(ui,f,true)
    ui.subtitle = label(f,LIST_X,671,780,23,"",nil,GOLD)
    ui.hint = label(f,LIST_X,739,780,26,"",nil,MUTED)
    ui.hint:SetWordWrap(true)
    footer(ui,f)
end

function compass.draw(ui)
    local f = ui.menu
    local w,h = UIParent:GetWidth(),UIParent:GetHeight()
    local percent = tonumber(app.setting("menuScale")) or app.DEFAULTS.menuScale
    local scale = math.min(w/W,h/H)*math.max(50,math.min(100,percent))/100
    if scale>0 then
        -- Leave room below for the hotbar. At full size the lift goes to
        -- zero, so the compass still fits narrower and ultrawide screens.
        local lift = math.min(H*.07,math.max(0,h/scale-H)*.25)
        if scale ~= ui.lastScale or lift ~= ui.lastLift then
            f:SetScale(scale)
            f:ClearAllPoints()
            f:SetPoint("CENTER",UIParent,"CENTER",0,lift)
            ui.lastScale,ui.lastLift = scale,lift
        end
    end
    local style = pad.style()
    for i,b in ipairs(ui.tabs) do
        b.active = i==opts.page
        if b.active then
            b.medal:SetTexCoord(.5,1,0,1)
            b.hover:Hide()
            focusLight(ui.light,b.angle)
        else
            b.medal:SetTexCoord(0,.5,0,1)
        end
        b.text:SetTextColor(unpack(b.active and GOLD or IVORY))
    end
    local triggers = ui.tabs[2]
    fit(triggers.left,pad.keyName("PADLTRIGGER",style),24,16)
    fit(triggers.right,pad.keyName("PADRTRIGGER",style),24,16)
    -- Keep the logical row index stable across mouse clicks, device refresh
    -- and layout confirmation. Scroll only when the cursor leaves the window.
    local list,index = opts.pages[opts.page],opts.index
    local first = ui.lastPage==opts.page and ui.first or 1
    first = math.max(1,index-VISIBLE+1,math.min(first,index))
    ui.first,ui.lastPage = first,opts.page
    local last = math.min(#list,first+VISIBLE-1)
    ui.up:SetShown(first>1)
    ui.down:SetShown(last<#list)
    for i,row in ipairs(ui.rows) do
        local visible = i>=first and i<=last
        row:SetShown(visible)
        if visible then
            local data,active = list[i],index==i
            if row.first ~= first then
                row:ClearAllPoints()
                place(row,f,LIST_X,FIRST_Y+(i-first)*PITCH)
                row.first = first
            end
            row.glow:SetShown(active)
            row.marker:SetShown(active)
            fit(row.name,opts.label(data),458,36)
            fit(row.value,opts.value(data,opts.confirm),198,36)
            row.name:SetTextColor(unpack(active and GOLD or IVORY))
            row.value:SetTextColor(unpack(active and GOLD or IVORY))
            local adjustable = active and not data.move and not data.reset
            row.minus:SetShown(adjustable)
            row.plus:SetShown(adjustable)
        end
    end
    ui.subtitle:SetText(app.Theme.summary().."   /   v"..app.VERSION)
    ui.hint:SetText(opts.hint())
    drawFooter(ui,style)
    f:Show()
end
