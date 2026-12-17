-- Run lua tests/minimap.lua from the project root using Lua 5.1.
local app = { Integration={} }
local count, combat, held, cursorX, cursorY, after
local launches = {}
function app.Integration.launch(page) launches[#launches+1]=page or "default" end
function InCombatLockdown() return combat end
function IsMouseButtonDown(key) assert(key=="LeftButton") return held end
function GetCursorPosition() return cursorX, cursorY end
C_Timer = { After=function(t, fn) assert(t==0) after=fn end }
local noop = function() end
local function close(x,y) return math.abs(x-y)<0.00001 end

GameTooltip = {lines={}}
function GameTooltip:SetOwner(owner) self.owner=owner self.lines={} end
function GameTooltip:GetOwner() return self.owner end
function GameTooltip:AddLine(line) self.lines[#self.lines+1]=line end
function GameTooltip:Show() self.shown=true end
function GameTooltip:Hide() self.shown=false self.owner=nil end

count=0
function CreateFrame(kind, name, parent, template)
    if kind=="Frame" then return { SetScript=noop, RegisterEvent=noop } end
    assert(kind=="Button" and name=="AstraPadMinimapButton" and (parent==Minimap or parent==MinimapBackdrop) and not template)
    count=count+1
    local b = {parent=parent,scripts={},shows=0}
    function b:SetSize(w,h) self.width,self.height=w,h end
    function b:GetParent() return self.parent end
    function b:SetPoint(a,rel,c,x,y)
        assert(a=="CENTER" and rel==Minimap and c=="CENTER")
        self.x,self.y=x,y
    end
    function b:SetScript(key,fn) self.scripts[key]=fn end
    function b:fire(key,...) return assert(self.scripts[key])(self,...) end
    function b:GetName() return name end
    function b:IsObjectType(t) return t==kind end
    function b:IsShown() return self.shown end
    function b:IsVisible() return self.shown and not self.parent.hidden end
    function b:Show()
        local visible = self:IsVisible()
        self.shown=true
        self.shows=self.shows+1
        if not visible and self:IsVisible() then self:fire("OnShow") end
    end
    function b:Hide() self.shown=false self:fire("OnHide") end
    function b:CreateTexture()
        return {SetSize=noop,SetPoint=noop,SetTexture=function(t,path) t.path=path end}
    end
    function b:RegisterForClicks(a,b) assert(a=="LeftButtonUp" and b=="RightButtonUp") end
    function b:RegisterForDrag(key) assert(key=="LeftButton") end
    b.SetHighlightTexture,b.SetFrameStrata,b.SetFrameLevel=noop,noop,noop
    b.ClearAllPoints,b.SetClampedToScreen=noop,noop
    return b
end
assert(loadfile("AstraPad/Core.lua"))("AstraPad",app)
local saved = app.db()
assert(loadfile("AstraPad/Minimap.lua"))("AstraPad",app)
app.loaders[1]()
assert(count==0)
Minimap={w=140,h=140}
function Minimap:GetCenter() return 400,200 end
function Minimap:GetWidth() return self.w end
function Minimap:GetHeight() return self.h end
function Minimap:GetFrameLevel() return 2 end
function Minimap:GetEffectiveScale() return 0.5 end
function Minimap:HookScript(event,fn) self[event]=fn end
assert(app.Minimap.status()=="waiting for minimap")
app.handlers.PLAYER_ENTERING_WORLD[1]()
local b=app.Minimap.button
assert(count==1 and b.shown and b.width>=20 and b.icon.path==app.ICON)
assert(b.parent==Minimap and app.Minimap.status()=="on (minimap rim, visible)")
assert(close(b.x,75*math.cos(math.rad(155))) and close(b.y,75*math.sin(math.rad(155))))
b:fire("OnEnter")
assert(GameTooltip.shown and GameTooltip.lines[1]:find(app.ICON,1,true) and #GameTooltip.lines==4)
b:fire("OnClick","LeftButton")
b:fire("OnClick","RightButton")
assert(not GameTooltip.shown and launches[1]=="default" and launches[2]==2)
combat=true
b:fire("OnClick","LeftButton")
b:fire("OnDragStart")
assert(#launches==2 and not b.scripts.OnUpdate)
combat=false
print("PASS: native minimap launcher, tooltip, menu and trigger shortcuts, combat guard")

held,cursorX,cursorY=true,200,150
b:fire("OnDragStart")
b:fire("OnUpdate")
assert(close(saved.minimapAngle,90) and close(b.x,0) and close(b.y,75))
b:fire("OnDragStop")
b:fire("OnClick","LeftButton")
assert(not b.scripts.OnUpdate and #launches==2)
after()
function GetMinimapShape() return "SQUARE" end
Minimap.w,Minimap.h=200,160
Minimap:OnSizeChanged()
assert(close(b.y,85))
cursorX=250
b:fire("OnDragStart")
b:fire("OnUpdate")
assert(close(saved.minimapAngle,45) and close(b.x,105) and close(b.y,85))
held=false
b:fire("OnUpdate")
assert(not b.scripts.OnUpdate)
after()
app.store("minimapButton",false)
app.Minimap.refresh()
assert(not b.shown)
app.store("minimapButton",true)
app.Minimap.refresh()
assert(b.shown and count==1 and close(b.x,105))
print("PASS: scaled minimap drag, round and square edges, release, visibility and position")

_EBS_AddonVisible={[b]=true}
b.x,b.y=12,34
b:Hide()
app.Minimap.refresh()
Minimap:OnSizeChanged()
b:fire("OnDragStart")
assert(not b.shown and b.shows==2 and not b.scripts.OnUpdate and b.x==12 and b.y==34)
assert(app.Minimap.status()=="on (EllesmereUI, hidden)")
b.parent={}
b:Show()
_EBS_AddonVisible=nil
app.Minimap.refresh()
b:fire("OnDragStart")
b:fire("OnEnter")
assert(count==1 and not b.scripts.OnUpdate and b.x==12 and b.y==34 and #GameTooltip.lines==3)
b:fire("OnClick","RightButton")
assert(launches[3]==2)
print("PASS: collector-managed row and flyout keep their position, visibility and click actions")

-- A fresh login with the EUI scanner already registered. Its flyout grabs
-- direct Minimap children. OneForAll also accepts buttons on the backdrop.
MinimapBackdrop = {}
_EBS_AddonVisible = {}
OneForAllDB = {qol={}}
local function login()
    app.handlers,app.loaders={},{}
    count=0
    assert(loadfile("AstraPad/Minimap.lua"))("AstraPad",app)
    app.loaders[1]()
    app.handlers.PLAYER_ENTERING_WORLD[1]()
    assert(count==1)
    return app.Minimap.button
end
local function scanEUI(button)
    if button.parent==Minimap and button:IsObjectType("Button") and button.width>=20 then
        _EBS_AddonVisible[button]=button:IsShown()
        button:Hide()
    end
end
b=login()
scanEUI(b)
assert(b.parent==MinimapBackdrop and b:IsVisible() and next(_EBS_AddonVisible)==nil)
assert(close(b.x,105) and close(b.y,85))
assert(next(OneForAllDB.qol)==nil)
app.store("minimapButton",false)
app.Minimap.refresh()
assert(not b:IsShown() and app.Minimap.status()=="off (minimap rim, hidden)")
b=login()
assert(not b:IsShown())
app.store("minimapButton",true)
app.Minimap.refresh()
scanEUI(b)
assert(b:IsVisible() and count==1)
print("PASS: EUI and OneForAll without a collector keep one discoverable rim button across login and toggles")

local bar={hidden=true}
OneForAllMinimapCollectorBar=bar
OneForAllDB.qol.mmCollect=true
local function scanOFA(button)
    if OneForAllDB.qol.mmKeep and OneForAllDB.qol.mmKeep[button:GetName()] then return end
    assert(button.parent==MinimapBackdrop or button.parent==Minimap)
    assert(button:IsObjectType("Button") and button.width>=18 and button.width<=48 and button.width==button.height)
    button.parent=bar
    button.x,button.y=18,-22
    button:fire("OnHide")
end
b=login()
scanEUI(b)
held=true
b:fire("OnDragStart")
assert(b.scripts.OnUpdate)
scanOFA(b)
after()
assert(not b.scripts.OnUpdate and not app.Minimap.dragging and not app.Minimap.released)
assert(b:IsShown() and app.Minimap.status()=="on (OneForAll, parent hidden)")
bar.hidden=false
b:fire("OnShow")
b:fire("OnDragStart")
b:fire("OnEnter")
assert(not b.scripts.OnUpdate and #GameTooltip.lines==3)
b:fire("OnClick","LeftButton")
assert(launches[4]=="default" and app.Minimap.status()=="on (OneForAll, visible)")
Minimap.w,Minimap.h=240,220
Minimap:OnSizeChanged()
app.store("minimapButton",false)
app.Minimap.refresh()
assert(not b:IsShown() and not GameTooltip.shown)
app.store("minimapButton",true)
app.Minimap.refresh()
assert(b:IsShown() and b.parent==bar and b.x==18 and b.y==-22 and count==1)
print("PASS: OneForAll collection cancels drag and owns the launcher position, clicks and visibility")

-- The collector restores its saved points after SetParent fires OnShow.
OneForAllDB.qol.mmKeep={[b:GetName()]=true}
b.parent=MinimapBackdrop
b:fire("OnShow")
b.x,b.y=105,85
after()
scanEUI(b)
scanOFA(b)
assert(b.parent==MinimapBackdrop and close(b.x,125) and close(b.y,115))
b:fire("OnDragStart")
assert(b.scripts.OnUpdate)
b:fire("OnDragStop")
after()
assert(close(saved.minimapAngle,45) and OneForAllDB.qol.mmKeep[b:GetName()])
print("PASS: returning a kept button restores dragging and the saved angle at the current minimap size")
