-- A shortcut on the right page of WoW Forever's Start wheel. All artwork
-- belongs to AstraPad. Leave Blizzard's segment tables and bindings alone.
local _, app = ...
local radial = {status = "Waiting for the right page"}
app.Radial = radial
local badge, title, controller
local wheel, seat, armed, waiting, deadline

local function reset()
    if badge then badge:Hide() end
    wheel, seat, armed, waiting, deadline = nil, nil, nil, nil, nil
end

local function free(menu, page, i)
    local part = menu.SegmentList[i]
    return part and page.buttons[i] == nil and part.handler == nil and part.GetCenter
        and part.GetIconOffset and part.GetIconLabelAnchor
end

-- Select by screen position, independent of the client's numbering order.
-- Questie Forever Gamepad draws its own first empty segment. Reserve that
-- even though its icon doesn't appear in the native button table.
local function choose(menu, page)
    local reserve = app.loaded("QuestieForeverGamepad")
    local _, bottom = menu:GetCenter()
    if not bottom then return end
    bottom = bottom * menu:GetEffectiveScale()
    local chosen
    for i = 1, 8 do
        if free(menu, page, i) then
            if reserve then
                reserve = false
            else
                local part = menu.SegmentList[i]
                local _, cy = part:GetCenter()
                local _, dy = part:GetIconOffset("function")
                if cy and dy then
                    local y = (cy + dy) * part:GetEffectiveScale()
                    if y < bottom - 1 then bottom, chosen = y, i end
                end
            end
        end
    end
    return chosen
end

local function display(part)
    local x, y = part:GetCenter()
    if not x or not y then return false end
    local dx, dy = part:GetIconOffset("function")
    local lx, ly = part:GetIconLabelAnchor()
    if not (dx and dy and lx and ly) then return false end
    local ratio = part:GetEffectiveScale() / UIParent:GetEffectiveScale()
    if not badge then
        badge = CreateFrame("Frame", nil, UIParent)
        badge:SetFrameStrata("FULLSCREEN_DIALOG")
        badge:EnableMouse(false)
        local icon = badge:CreateTexture(nil, "ARTWORK")
        icon:SetAllPoints()
        icon:SetTexture(app.ICON)
        title = badge:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        title:SetText("AstraPad")
    end
    badge:SetSize(48 * ratio, 48 * ratio)
    badge:ClearAllPoints()
    badge:SetPoint("CENTER", UIParent, "BOTTOMLEFT", (x+dx)*ratio, (y+dy)*ratio)
    title:SetScale(ratio)
    title:ClearAllPoints()
    title:SetPoint("CENTER", badge, "CENTER", lx, ly)
    badge:Show()
    return true
end

local function canLaunch()
    return app.active and not InCombatLockdown() and app.gamepad()
        and not app.Options.open and not app.CrossbarEdit.active
        and not (SettingsPanel and SettingsPanel:IsShown())
        and app.Crossbar.enabled and not app.Crossbar.editorShown()
end

-- Dismiss through an addon-owned secure frame. The native menu must
-- complete its own cleanup before the controller menu can claim a key.
local function dismiss(menu)
    controller = controller or CreateFrame("Frame", nil, UIParent, "SecureHandlerBaseTemplate")
    controller:SetFrameRef("startMenu", menu)
    SecureHandlerExecute(controller, [[
        local parentMenu = self:GetFrameRef("startMenu")
        if parentMenu and parentMenu:IsShown() then parentMenu:Hide(true) end
    ]])
end

local function finish(menu)
    if menu:IsShown() then reset() return end
    if GetTime() > deadline then
        radial.status = "The wheel kept controller focus. Use /apad."
        reset()
        return
    end
    if menu.inputBindings and GamepadMode and GamepadMode.IsBindingGroupActive
        and app.ask(GamepadMode.IsBindingGroupActive, menu.inputBindings) ~= false then return end
    if app.Crossbar.state().mode ~= "none" then return end
    reset()
    app.Integration.launch(1)
    radial.status = app.Options.open and "Opened AstraPad" or "Use /apad"
end

local function poll(menu)
    if not canLaunch() or (menu.IsForbidden and menu:IsForbidden()) then reset() return end
    if waiting then
        if menu == wheel then finish(menu) else reset() end
        return
    end
    local page = menu.mainMenuPages and menu.mainMenuPages[3]
    if not page or page ~= menu.currentPage or menu.isCancelled or type(page.buttons) ~= "table"
        or type(menu.SegmentList) ~= "table" then reset() return end
    if menu ~= wheel or not seat or not free(menu, page, seat) then
        reset()
        wheel, seat = menu, choose(menu, page)
        if not seat then radial.status = "No free lower slot. Use /apad." return end
        if not display(menu.SegmentList[seat]) then reset() return end
        radial.status = "Right page, slot "..seat
    end
    -- Require an actual stick selection followed by a return to center.
    -- Page changes, cancellation and passing through another slot disarm it.
    local index = menu.currentIndex
    if armed and index == 0 and type(menu.lastDistanceSq) == "number" and menu.lastDistanceSq < 0.04 then
        badge:Hide()
        armed = false
        if pcall(dismiss, menu) and not menu:IsShown() then
            waiting, deadline = true, GetTime() + 0.4
        else
            radial.status = "Wheel could not close. Use /apad."
            reset()
        end
        return
    end
    armed = index == seat
end

app.onLoad(function()
    local listener = CreateFrame("Frame")
    listener:SetScript("OnUpdate", function(self)
        local menu = GamepadRadial
        if not menu or (not waiting and not menu:IsShown()) then
            if wheel then reset() end
            return
        end
        local ok = pcall(poll, menu)
        if not ok then
            reset()
            radial.status = "Wheel unavailable on this client. Use /apad."
            self:SetScript("OnUpdate", nil)
        end
    end)
end)
app.on("PLAYER_REGEN_DISABLED", reset)
app.on("PLAYER_LEAVING_WORLD", reset)
