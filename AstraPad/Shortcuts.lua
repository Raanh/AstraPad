local _, app = ...
local bar = app.Crossbar

-- Adapted from XIV Forever's shoulder zoom. Keep the receiver separate from
-- the secure hotbar and from Blizzard's own gamepad listener.
local zoom = CreateFrame("Frame")
zoom:Hide()
if not (zoom.EnableGamePadStick and C_GamePad and C_GamePad.GetDeviceMappedState
    and C_GamePad.StickIndexToConfigName and CameraZoomIn and CameraZoomOut) then return end

local stickIndex, speed, amount

local function release()
    if amount then
        amount = nil
        zoom:EnableGamePadStick(false)
    end
end

local function stop()
    release()
    zoom:Hide()
end

local function wheelOpen()
    return (app.SpellWheel and app.SpellWheel.owner) or (app.ClassWheels and app.ClassWheels.current())
end

local function available()
    if wheelOpen() then return false end
    if not app.gamepad() or app.CrossbarEdit.active or (app.Options and app.Options.open) then return false end
    if UIParent and not UIParent:IsVisible() then return false end
    -- Window binding updates can be deferred in combat. Yield immediately
    -- if a menu owns the gamepad or the native HUD already handles zoom.
    local manager = GamepadSharedUtility and GamepadSharedUtility.InputBindingManager
    if manager and manager.IsOnlyCoreBindingSetActive and not manager:IsOnlyCoreBindingSetActive() then return false end
    return not (GamepadMode and GamepadMode.IsHUDBindingModifierDown and GamepadMode.IsHUDBindingModifierDown())
end

local function vertical(x, y)
    return math.abs(y) >= 0.25 and math.abs(y) >= math.abs(x)
end

zoom:SetScript("OnGamepadStick", function(_, stick, x, y)
    if stick ~= "Camera" or not amount then return true end
    if wheelOpen() then stop(); return true end
    if not vertical(x, y) then
        release()
        return true
    end
    amount = y
    return false
end)
zoom:EnableGamePadStick(false)

zoom:SetScript("OnUpdate", function(_, elapsed)
    if not available() then return stop() end
    if not amount then
        -- Wait for deliberate vertical input before intercepting the camera.
        local state = C_GamePad.GetDeviceMappedState()
        local stick = state and state.sticks[stickIndex]
        if not stick then return stop() end
        if not vertical(stick.x, stick.y) then return end
        amount = stick.y
        zoom:EnableGamePadStick(true)
    end
    if amount > 0 then
        CameraZoomIn(speed * amount * elapsed)
    else
        CameraZoomOut(-speed * amount * elapsed)
    end
end)

bar.onChange(function()
    local state = bar.state()
    if not bar.enabled or not state.layer or state.window or not available() then return stop() end
    if zoom:IsShown() then return end
    local pad = C_GamePad.GetDeviceMappedState()
    for i = 1, pad and pad.stickCount or 0 do
        if C_GamePad.StickIndexToConfigName(i - 1) == "Camera" then
            stickIndex = i
            speed = tonumber(app.ask(C_CVar and C_CVar.GetCVar, "cameraZoomSpeed")) or 20
            zoom:Show()
            return
        end
    end
end)

app.on("GAME_PAD_ACTIVE_CHANGED", function(_, active)
    if not active then stop() end
end)
app.on("GAME_PAD_DISCONNECTED", stop)
app.on("GAME_PAD_CONFIGS_CHANGED", stop)
app.on("PLAYER_LEAVING_WORLD", stop)
app.on("PLAYER_LOGOUT", stop)
