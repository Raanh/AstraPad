local _, app = ...
local opts, theme = app.Options, app.Theme
local ui = { rows={}, tabs={}, labels={}, accents={} }
app.OptionsView = ui
local W, ROW, HEADER, FOOTER = 492, 40, 96, 98

local function fill(parent, r,g,b,a, layer)
    local tex = parent:CreateTexture(nil, layer or "BACKGROUND")
    tex:SetAllPoints()
    tex:SetColorTexture(r,g,b,a or 1)
    return tex
end
local function stripe(parent, width, height, point, x, y)
    local tex = parent:CreateTexture(nil, "ARTWORK")
    tex:SetSize(width,height)
    tex:SetPoint(point,parent,point,x,y)
    ui.accents[#ui.accents+1] = tex
    return tex
end
local function label(parent, text, size, point, x,y, width, align)
    local fs = parent:CreateFontString(nil,"OVERLAY")
    fs:SetPoint(point,parent,point,x,y)
    if width then fs:SetWidth(width) end
    fs:SetJustifyH(align or "LEFT")
    fs:SetFont(theme.font(),size,"")
    fs:SetTextColor(.92,.94,.96)
    fs:SetText(text)
    ui.labels[#ui.labels+1] = {fs,size}
    return fs
end
local function control(parent, w,h, callback)
    local b = CreateFrame("Button",nil,parent)
    b:SetSize(w,h)
    b:RegisterForClicks("LeftButtonUp")
    b:SetScript("OnClick",callback)
    fill(b,1,1,1,.07,"HIGHLIGHT")
    return b
end
local function centeredButton(parent, text, w,h, callback)
    local b = control(parent,w,h,callback)
    b.text = label(b,text,16,"CENTER",0,0,w,"CENTER")
    return b
end
local function panel(name)
    local f = CreateFrame("Frame",name,UIParent)
    f:Hide()
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    theme.panel(f)
    stripe(f,W,3,"TOP",0,0)
    return f
end
local function accent(fs, active)
    if active then fs:SetTextColor(theme.accent()) else fs:SetTextColor(.75,.79,.84) end
end
local function paint(menu)
    theme.panel(menu)
    local font = theme.font()
    if font ~= ui.font then
        ui.font = font
        for _, entry in ipairs(ui.labels) do
            entry[1].promptFont = nil
            entry[1]:SetFont(font,entry[2],"")
        end
    end
    local r,g,b = theme.accent()
    for _, tex in ipairs(ui.accents) do tex:SetColorTexture(r,g,b,1) end
end

-- A controller or skin change can replace "X" with "Square" in a wider
-- font. Measure the full label before fitting it back into the same control.
local function prompt(fs, text, width, size)
    if fs.promptFont == ui.font and fs:GetText() == text then return end
    fs.promptFont = ui.font
    fs:SetWordWrap(false)
    fs:SetWidth(0)
    fs:SetFont(ui.font,size,"")
    fs:SetText(text)
    local measured = fs:GetStringWidth()
    if measured > width then
        fs:SetFont(ui.font,math.max(1,math.floor(size * width / measured)),"")
    end
    fs:SetWidth(width)
end

local function rowButton(parent,i,interact)
    local row = control(parent,W-24,ROW-2,function() interact(i) end)
    row.bg = fill(row,.11,.14,.17,1)
    row.marker = stripe(row,3,ROW-2,"LEFT",0,0)
    row.name = label(row,"",16,"LEFT",14,0,246)
    row.value = label(row,"",16,"RIGHT",-38,0,146,"CENTER")
    local function step(delta) interact(i,delta) end
    row.minus = centeredButton(row,"<",38,ROW-2,function() step(-1) end)
    row.minus:SetPoint("RIGHT",row,"RIGHT",-184,0)
    row.plus = centeredButton(row,">",38,ROW-2,function() step(1) end)
    row.plus:SetPoint("RIGHT")
    row:EnableMouseWheel(true)
    row:SetScript("OnMouseWheel",function(_,d) step(d>0 and 1 or -1) end)
    return row
end

-- The drag surface is an independent, ordinary frame. Never drag a secure
-- unit button or change its anchors from an in-combat input handler.
local function mouse()
    local x,y = GetCursorPosition()
    local k = UIParent:GetEffectiveScale()*app.Layout.unit()
    return x/k,y/k
end
local function tick()
    if not opts.open or not opts.moving or InCombatLockdown() then return end
    local drag = opts.dragging
    if drag then
        if not IsMouseButtonDown("LeftButton") then opts.dragging=nil return end
        local x,y = mouse()
        local dx,dy = math.floor(x-drag.x+.5),math.floor(y-drag.y+.5)
        if dx ~= drag.dx or dy ~= drag.dy then
            drag.dx,drag.dy = dx,dy
            opts.drag(drag.startX+dx,drag.startY+dy)
        end
    end
    if opts.held and GetTime()>=opts.repeatAt then
        -- Stop on a missed release rather than moving the frame indefinitely.
        if GetTime()>=opts.repeatEnd then opts.held=nil return end
        opts.repeatAt = GetTime()+.075
        opts.input(opts.held)
    end
end
local function buildMover()
    local f = CreateFrame("Frame","AstraPadLayoutHandle",UIParent)
    ui.handle = f
    f:Hide()
    f:SetFrameStrata("HIGH")
    f:EnableMouse(true)
    f:EnableMouseWheel(true)
    ui.tint = fill(f,.05,.78,.62,.1)
    ui.edges = {}
    for i,point in ipairs({"TOP","BOTTOM","LEFT","RIGHT"}) do
        ui.edges[i] = stripe(f,1,1,point,0,0)
    end
    f:SetScript("OnMouseWheel",function(_,d) opts.zoom(d>0 and 1 or -1) end)
    f:SetScript("OnMouseDown",function(_,button)
        if button~="LeftButton" or not opts.moving or InCombatLockdown() then return end
        local x,y = mouse()
        opts.dragging={x=x,y=y,startX=app.setting(opts.moving.."X"),startY=app.setting(opts.moving.."Y")}
    end)
    f:SetScript("OnMouseUp",function() opts.dragging=nil end)
    f:SetScript("OnUpdate",tick)
    local tools = panel("AstraPadMoveControls")
    ui.tools = tools
    tools:SetSize(W,129)
    ui.position = label(tools,"",17,"TOP",0,-14,W-20,"CENTER")
    ui.guide = label(tools,"",14,"TOP",0,-44,W-16,"CENTER")
    local function tool(action,x,w)
        local b = centeredButton(tools,"",w,38,function() opts.input(action) end)
        fill(b,.12,.16,.19,1)
        b:SetPoint("BOTTOMLEFT",tools,"BOTTOMLEFT",x,13)
        return b
    end
    ui.prev = tool("prev",13,52)
    ui.next = tool("next",69,52)
    ui.fine = tool("fine",125,124)
    ui.undo = tool("cancel",253,111)
    ui.done = tool("accept",368,111)
end
-- The embedded Settings canvas keeps its own selection and mouse controls.
local function buildContents(screen,switchPage,interact)
    local f = screen.menu
    screen.icon = f:CreateTexture(nil, "ARTWORK")
    screen.icon:SetTexture(app.ICON)
    screen.icon:SetSize(32,32)
    screen.icon:SetPoint("TOPLEFT",f,"TOPLEFT",15,-11)
    screen.title = label(f,"AstraPad",22,"TOPLEFT",55,-17)
    screen.subtitle = label(f,"",13,"TOPRIGHT",-20,-22,278,"RIGHT")
    local tabWidth = (W-24)/#opts.pages
    local count=0
    for i,page in ipairs(opts.pages) do
        local tab = centeredButton(f,page.title,tabWidth,36,function() switchPage(i) end)
        tab:SetPoint("TOPLEFT",f,"TOPLEFT",12+(i-1)*tabWidth,-51)
        tab.fill = fill(tab,.07,.1,.13,1)
        tab.mark = stripe(tab,tabWidth-4,2,"BOTTOM",0,0)
        screen.tabs[i] = tab
        count=math.max(count,#page)
    end
    for i=1,count do screen.rows[i]=rowButton(f,i,interact) end
    screen.hint = label(f,"",14,"BOTTOMLEFT",21,50,W-42)
    screen.hint:SetTextColor(.75,.79,.84)
end
local function showMove(scale)
    local key=opts.moving
    local left,bottom,w,h=opts.rect(key)
    local x,y=app.setting(key.."X"),app.setting(key.."Y")
    local handle=ui.handle
    handle:SetScale(scale)
    handle:SetSize(w,h)
    handle:ClearAllPoints()
    handle:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",left+x,bottom+y)
    for i,edge in ipairs(ui.edges) do
        if i<=2 then edge:SetSize(w,2) else edge:SetSize(2,h) end
    end
    local r,g,b=theme.accent()
    ui.tint:SetColorTexture(r,g,b,.12)
    ui.tools:SetScale(scale)
    ui.tools:ClearAllPoints()
    if bottom+y+h/2 > app.Layout.SCREEN/2 then
        ui.tools:SetPoint("BOTTOM",UIParent,"BOTTOM",0,48)
    else
        ui.tools:SetPoint("TOP",UIParent,"TOP",0,-48)
    end
    ui.position:SetText(app.iconTag(22).."  "..string.format("%s     X  %d     Y  %d     Scale  %d%%",
        key=="party" and "Party" or "Hotbar",x,y,app.setting(key.."Scale")))
    local style = app.Pad.style()
    local function keyName(key) return app.Pad.keyName(key,style) end
    local leftKey, rightKey = keyName("PADLSHOULDER"), keyName("PADRSHOULDER")
    prompt(ui.guide,"Drag or use D-pad   /   Wheel or "..leftKey.."/"..rightKey..
        " to resize   /   "..keyName("PAD4").."  Reset",W-16,14)
    local function tool(button,key,action)
        prompt(button.text,key.."  "..action,button:GetWidth()-8,16)
    end
    tool(ui.prev,leftKey,"-")
    tool(ui.next,rightKey,"+")
    tool(ui.fine,keyName("PAD3"),opts.fine and "Coarse" or "Fine")
    tool(ui.undo,keyName("PAD2"),"Undo")
    tool(ui.done,keyName("PAD1"),"Done")
    accent(ui.done.text,true)
    accent(ui.position,true)
    ui.menu:Hide()
    handle:Show()
    ui.tools:Show()
end

local function drawContents(screen,page,index,confirm)
    local list = opts.pages[page]
    screen.subtitle:SetText(theme.summary().."   /   v"..app.VERSION)
    accent(screen.title,true)
    local r,g,b=theme.accent()
    local br,bg,bb=theme.background()
    for i,tab in ipairs(screen.tabs) do
        local active=page==i
        tab.mark:SetShown(active)
        local lift = active and .14 or 0
        tab.fill:SetColorTexture(br+r*lift,bg+g*lift,bb+b*lift,1)
        accent(tab.text,active)
    end
    for i,row in ipairs(screen.rows) do
        local data=list[i]
        row:SetShown(data~=nil)
        if data then
            local active=i==index
            row.marker:SetShown(active)
            local lift = active and .13 or 0
            row.bg:SetColorTexture(br+.035+r*lift,bg+.035+g*lift,bb+.035+b*lift,1)
            prompt(row.name,opts.label(data),228,16)
            prompt(row.value,opts.value(data,confirm),142,16)
            accent(row.value,active or (data.boolean and app.setting(data.key)))
            local interactive=not data.move and not data.reset
            row.minus:SetShown(interactive)
            row.plus:SetShown(interactive)
        end
    end
end

function ui.buildSettings(host,switchPage,interact,launch)
    local f = CreateFrame("Frame",nil,host)
    local screen = {menu=f,tabs={},rows={},page=1}
    f:SetPoint("TOP",host,"TOP",0,0)
    stripe(f,W,3,"TOP",0,0)
    buildContents(screen,switchPage,interact)
    local function fit()
        local w,h = host:GetWidth(),host:GetHeight()
        if w<=0 or h<=0 then return end
        -- Size only the current tab. Spend spare row padding before
        -- shrinking text, and keep each setting's arrows inside its row.
        local count = #opts.pages[screen.page]
        local scale = math.min(1,w/W)
        local room = h/scale - HEADER - FOOTER
        local step = math.max(27,math.min(ROW,math.floor(room/count)))
        if step ~= screen.step then
            screen.step = step
            for i,row in ipairs(screen.rows) do
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT",f,"TOPLEFT",12,-HEADER-(i-1)*step)
                row:SetSize(W-24,step-2)
                row.marker:SetSize(3,step-2)
                row.minus:SetSize(38,step-2)
                row.plus:SetSize(38,step-2)
            end
        end
        local height = HEADER + step*count + FOOTER
        f:SetSize(W,height)
        f:SetScale(math.min(scale,h/height))
    end
    host:SetScript("OnSizeChanged",fit)
    screen.fit = fit
    fit()
    screen.launcher = centeredButton(f,"Controller menu",190,34,launch)
    screen.launcher:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-12,10)
    fill(screen.launcher,.12,.16,.19,1)
    screen.foot = label(f,"Per-character settings",14,"BOTTOMLEFT",21,20,245)
    return screen
end

function ui.drawSettings(screen,page,index,confirm,hint,cancel)
    if page ~= screen.page then
        screen.page = page
        screen.fit()
    end
    paint(screen.menu)
    drawContents(screen,page,index,confirm)
    screen.hint:SetText(hint or opts.hint(opts.pages[page][index]))
    screen.launcher.text:SetText(cancel and "Cancel" or "Controller menu")
    accent(screen.launcher.text,true)
end

function ui.draw()
    if InCombatLockdown() or not opts.open then return end
    if not ui.menu then
        app.Compass.build(ui)
        buildMover()
    end
    if opts.moving then
        paint(ui.tools)
        return showMove(app.Layout.unit())
    end
    ui.tools:Hide()
    ui.handle:Hide()
    app.Compass.draw(ui)
end

app.on("UI_SCALE_CHANGED",ui.draw)
app.on("DISPLAY_SIZE_CHANGED",ui.draw)

function ui.hide()
    if not ui.menu then return end
    ui.menu:Hide()
    ui.tools:Hide()
    ui.handle:Hide()
end
