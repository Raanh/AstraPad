-- Run lua tests/shortcuts.lua from the project root using Lua 5.1.
local events, changed = {}
local state, bar = {}, {enabled = true}
function bar.onChange(fn) changed = fn end
function bar.state() return state end
local app = {Crossbar = bar, CrossbarEdit = {}, Options = {}}
function app.on(event, fn) events[event] = fn end
function app.ask(fn, ...) if fn then return fn(...) end end
function app.gamepad() return true end

local receiver
function CreateFrame(kind, name, parent, template)
    assert(kind == "Frame" and not name and not parent and not template and not receiver)
    receiver = {shown = true, captures = 0}
    function receiver:Hide() self.shown = false end
    function receiver:Show() self.shown = true end
    function receiver:IsShown() return self.shown end
    function receiver:SetScript(event, fn) self[event] = fn end
    function receiver:EnableGamePadStick(enable)
        if enable then
            assert(self.shown and not self.taken)
            self.captures = self.captures + 1
        end
        self.taken = enable
    end
    return receiver
end

local core, hud, visible, speed = true, false, true, "12"
UIParent = {IsVisible = function() return visible end}
GamepadSharedUtility = {InputBindingManager = {IsOnlyCoreBindingSetActive = function() return core end}}
GamepadMode = {IsHUDBindingModifierDown = function() return hud end}
C_CVar = {GetCVar = function(name) assert(name == "cameraZoomSpeed") return speed end}
local camera = {x = 0, y = 0}
local device = {stickCount = 2, sticks = {{x = 0, y = 1}, camera}}
local pad, cameraIndex = device, 1
C_GamePad = {
    GetDeviceMappedState = function() return pad end,
    StickIndexToConfigName = function(i) return i == cameraIndex and "Camera" or "Movement" end,
}
local distance = 0
function CameraZoomIn(step) assert(receiver.taken and step > 0) distance = distance + step end
function CameraZoomOut(step) assert(receiver.taken and step > 0) distance = distance - step end

assert(loadfile("AstraPad/Shortcuts.lua"))("AstraPad", app)
local function tick()
    if receiver.shown then receiver:OnUpdate(0.5) end
end
local function stopped()
    local before = distance
    tick()
    assert(not receiver.shown and not receiver.taken and distance == before)
end
local function start()
    camera.x, camera.y = 0, 0.5
    state.layer = true
    changed()
    assert(receiver.shown and not receiver.taken)
    tick()
    assert(receiver.taken)
end

changed()
stopped()
state.layer = true
changed()
tick() -- the movement stick alone must not capture or zoom
camera.x, camera.y = 0, 0.24
tick()
camera.x, camera.y = 0.9, 0.6
tick()
assert(distance == 0 and receiver.captures == 0)
camera.x, camera.y = 0, 0.5
tick()
assert(distance == 3 and receiver.captures == 1)
assert(receiver:OnGamepadStick("Movement", 0, 0) and receiver.taken)
changed() -- unrelated notifications must not reset or recapture the stick
assert(receiver.taken and not receiver:OnGamepadStick("Camera", 0, -0.75))
tick()
assert(distance == -1.5 and receiver.captures == 1)
assert(receiver:OnGamepadStick("Camera", 1, 0.4) and not receiver.taken)
start()
assert(receiver:OnGamepadStick("Camera", 0, 0) and not receiver.taken)
start()
state.layer = false
changed()
stopped()

-- Native flyouts are core bindings and may appear between zoom frames.
local native
app.ClassWheels={current=function() return native end}
start()
native=true
assert(receiver:OnGamepadStick("Camera",0,.75),"first native input must propagate")
stopped()
changed()
stopped()
native=nil
start()
native=true
tick()
stopped()
native=nil
app.ClassWheels=nil
print("PASS: shoulder zoom yields the first right-stick event to the native wheel")

for _, event in ipairs({"GAME_PAD_DISCONNECTED", "GAME_PAD_CONFIGS_CHANGED",
    "GAME_PAD_ACTIVE_CHANGED", "PLAYER_LEAVING_WORLD", "PLAYER_LOGOUT"}) do
    start()
    events[event](event, false)
    stopped()
end
start()
core = false
tick() -- no binding notification in combat
stopped()
core = true
start()
state.window = true
changed()
stopped()
state.window = false
start()
bar.enabled = false
changed()
stopped()
bar.enabled = true
for _, block in ipairs({
    function(v) app.Options.open = v end,
    function(v) app.CrossbarEdit.active = v end,
    function(v) hud = v end,
    function(v) visible = not v end,
}) do
    start()
    block(true)
    tick()
    stopped()
    block(false)
end
pad = nil
changed()
stopped()
pad, cameraIndex = device, nil
changed()
stopped()
cameraIndex, speed = 0, nil
local before = distance
changed()
tick() -- the mapped camera is now the first stick, with fallback speed 20
assert(distance == before + 10)
state.layer = false
changed()
stopped()
print("PASS: shoulder zoom direction, camera release, UI focus, controller disconnect and fallback speed")
