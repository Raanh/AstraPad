-- Test with the observed three-page wheel and delayed gamepad focus release.
-- No client menu records may be edited to add a shortcut.
local listener, badge, now, combat, bound, questie = nil, nil, 1, false, false, false
local controls = {open=false}
local app = {
    ICON="AstraPadIcon", active=true, Options=controls, CrossbarEdit={},
    Crossbar={enabled=true, editorShown=function() return false end, state=function() return {mode="none"} end},
    onLoad=function(fn) fn() end, on=function() end, gamepad=function() return true end,
    loaded=function(name) return questie and name=="QuestieForeverGamepad" end,
    ask=function(f, ...) return f(...) end, Integration={},
}
local starts = 0
function app.Integration.launch(page)
    assert(page==1 and not bound and not combat and not controls.open)
    assert(not GamepadRadial:IsShown())
    starts, controls.open = starts+1, true
end
function GetTime() return now end
function InCombatLockdown() return combat end
GamepadMode = { IsBindingGroupActive = function(group)
    assert(group==GamepadRadial.inputBindings)
    return bound
end }
local function nop() end
local Frame = { SetScale=nop, SetSize=nop, SetFrameStrata=nop, EnableMouse=nop,
    SetAllPoints=nop, SetText=nop, ClearAllPoints=nop, SetTexture=nop }
Frame.__index=Frame
function Frame:GetEffectiveScale() return self==UIParent and 1 or 0.75 end
function Frame:SetPoint(_,_,_,x,y) self.x,self.y=x,y end
function Frame:GetCenter() return self.x,self.y end
function Frame:Show() self.shown=true end
function Frame:Hide() self.shown=false end
function Frame:IsShown() return self.shown end
function Frame:GetIconOffset() return 0,-4 end
function Frame:GetIconLabelAnchor() return 0,-60 end
function Frame:SetScript(event,fn) self[event]=fn end
function Frame:SetFrameRef(name,value) self[name]=value end
function Frame:GetFrameRef(name) return self[name] end
function CreateFrame()
    local f=setmetatable({},Frame)
    if not UIParent then return f end
    if not listener then listener=f elseif not badge then badge=f end
    return f
end
Frame.CreateTexture, Frame.CreateFontString = CreateFrame, CreateFrame
function SecureHandlerExecute(frame,body)
    assert(not combat)
    assert(loadstring("return function(self) "..body.." end"))()(frame)
end
UIParent=CreateFrame()
assert(loadfile("AstraPad/Radial.lua"))("AstraPad",app)
local page={buttons={[2]="Calendar",[3]="Clock",[7]="PvP"}}
local wheel=setmetatable({mainMenuPages={{},{},page},currentIndex=0,lastDistanceSq=0,
    shown=true,inputBindings={},x=1100,y=520,SegmentList={}},Frame)
GamepadRadial=wheel
for i=1,8 do
    local angle=(i-1)*math.pi/4
    wheel.SegmentList[i]=setmetatable({x=wheel.x+150*math.sin(angle),y=wheel.y+150*math.cos(angle),
        handler=page.buttons[i]},Frame)
end
local function tick(i,distance)
    now=now+.016
    wheel.currentIndex, wheel.lastDistanceSq=i,distance or (i==0 and 0 or 1)
    listener:OnUpdate(.016)
    assert(listener.OnUpdate, "radial listener failed")
end
wheel.currentPage=wheel.mainMenuPages[2]
tick(0)
assert(not badge)
wheel.currentPage=page
questie=true
tick(0)
assert(badge.shown and badge.x==825 and badge.y==(520-150-4)*0.75)
assert(not page.buttons[5] and not wheel.SegmentList[5].handler)
tick(1) tick(0) -- Questie's first empty segment
tick(5) tick(7) tick(0)
tick(5) tick(0,.5)
assert(starts==0 and wheel.shown)
tick(5)
wheel.isCancelled=true
tick(0)
assert(wheel.shown and not badge.shown)
wheel.isCancelled=false
tick(5)
wheel.currentPage=wheel.mainMenuPages[1]
tick(0)
wheel.currentPage=page
tick(0)
assert(starts==0 and wheel.shown)
print("PASS: bottom placement, wheel scale, Questie coexistence, native entries, cancellation and page changes")

tick(5)
bound=true
tick(0)
assert(not wheel.shown and not badge.shown and starts==0)
tick(0)
assert(starts==0)
bound=false
tick(0)
tick(0)
assert(starts==1 and controls.open)
controls.open=false
wheel:Show()
tick(5)
combat=true
tick(0)
assert(not badge.shown and starts==1 and wheel.shown)
combat=false
tick(5) tick(0)
bound=true
now=now+1
tick(0)
bound=false
tick(0)
assert(starts==1 and not controls.open)
print("PASS: wheel hands off exactly once after releasing gamepad focus, with combat and timeout cancellation")

wheel:Show()
tick(5)
page.buttons[5]="Native"
tick(0)
assert(starts==1 and wheel.shown and badge.shown and badge.x~=825)
wheel.SegmentList[4].handler="Other"
wheel.SegmentList[6].handler="Other"
tick(0)
assert(not badge.shown and page.buttons[5]=="Native")
page.buttons[5]=nil
wheel:Hide()
tick(0)
-- If Questie takes bottom, AstraPad selects one of the lower diagonals.
page.buttons[1]="Reserved"
wheel.SegmentList[6].handler=nil
wheel:Show()
tick(5) tick(0)
assert(badge.shown and badge.x<825 and wheel.shown and starts==1)
print("PASS: occupied bottom, full lower half and Questie's overlay never replace another shortcut")
