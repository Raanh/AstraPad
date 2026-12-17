local _, app = ...
local launcher = {}
app.Minimap = launcher

-- EllesmereUI groups direct Minimap children and hides them between opens.
-- OneForAll also scans MinimapBackdrop, but only lays out shown buttons.
-- Use that common, visible map layer so the two never claim the same button.
local function rimParent()
    if type(_G._EBS_AddonVisible) == "table" and MinimapBackdrop then
        return MinimapBackdrop
    end
    return Minimap
end

local function onRim(button)
    local collected = _G._EBS_AddonVisible
    return button:GetParent() == launcher.home and not (type(collected) == "table" and collected[button] ~= nil)
end

local function place(button)
    if not onRim(button) then return end
    local angle = math.rad(tonumber(app.setting("minimapAngle")) or 155)
    local x, y = math.cos(angle), math.sin(angle)
    if GetMinimapShape and GetMinimapShape() == "SQUARE" then
        local factor = math.max(math.abs(x), math.abs(y))
        x, y = x / factor, y / factor
    end
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", x * (Minimap:GetWidth()/2+5), y * (Minimap:GetHeight()/2+5))
end

local function hideTip(button)
    if GameTooltip:GetOwner() == button then GameTooltip:Hide() end
end

local function showTip(button)
    if launcher.dragging then return end
    GameTooltip:SetOwner(button, "ANCHOR_LEFT")
    GameTooltip:AddLine(app.iconTag(18).."  AstraPad", 0.1, 0.85, 0.68)
    GameTooltip:AddLine("Left-click to toggle options.", 1, 1, 1)
    GameTooltip:AddLine("Right-click for trigger assignments.", 1, 1, 1)
    if onRim(button) then GameTooltip:AddLine("Drag to move around the minimap.") end
    GameTooltip:Show()
end

local function stopDrag(button)
    if not launcher.dragging then return end
    launcher.dragging = nil
    button:SetScript("OnUpdate", nil)
    -- Some clients also emit a click on the release that ends a drag.
    launcher.released = true
    C_Timer.After(0, function() launcher.released = nil end)
end

local function drag(button)
    if not onRim(button) or InCombatLockdown() or not IsMouseButtonDown("LeftButton") then
        stopDrag(button)
        return
    end
    local cx, cy = Minimap:GetCenter()
    if not cx or not cy then return end
    local x, y = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    local angle = math.deg(math.atan2(y / scale - cy, x / scale - cx)) % 360
    app.store("minimapAngle", angle)
    place(button)
end

local function build()
    launcher.home = rimParent()
    local button = CreateFrame("Button", "AstraPadMinimapButton", launcher.home)
    launcher.button = button
    button:SetSize(32, 32)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(Minimap:GetFrameLevel()+8)
    button:SetClampedToScreen(true)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    local icon = button:CreateTexture(nil, "ARTWORK")
    button.icon = icon
    icon:SetSize(26, 26)
    icon:SetPoint("CENTER")
    icon:SetTexture(app.ICON)
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    button:SetScript("OnEnter", showTip)
    button:SetScript("OnLeave", hideTip)
    button:SetScript("OnClick", function(self, key)
        if launcher.dragging or launcher.released or InCombatLockdown() then return end
        hideTip(self)
        if key == "LeftButton" then app.Integration.launch()
        elseif key == "RightButton" then app.Integration.launch(2) end
    end)
    button:SetScript("OnDragStart", function(self)
        if not onRim(self) or InCombatLockdown() then return end
        hideTip(self)
        launcher.dragging = true
        self:SetScript("OnUpdate", drag)
    end)
    button:SetScript("OnDragStop", stopDrag)
    button:SetScript("OnHide", function(self)
        stopDrag(self)
        hideTip(self)
    end)
    Minimap:HookScript("OnSizeChanged", function()
        if onRim(button) then place(button) else launcher.resized = true end
    end)
    button:SetScript("OnShow", function(self)
        if launcher.resized and onRim(self) then
            -- OneForAll finishes restoring the old anchors after reparenting.
            launcher.resized = nil
            C_Timer.After(0, function() place(self) end)
        end
    end)
    return button
end

function launcher.refresh()
    if not Minimap then return end
    local button = launcher.button or build()
    place(button)
    -- Collectors can hide the button independently. Only signal a change
    -- when the character's own preference changes.
    local wanted = app.setting("minimapButton")
    if wanted == launcher.wanted then return end
    launcher.wanted = wanted
    if wanted then button:Show() else button:Hide() end
end

function launcher.status()
    local button = launcher.button
    if not button then return "waiting for minimap" end
    local parent = button:GetParent()
    local where = "minimap rim"
    if not onRim(button) then
        if parent and parent == _G.OneForAllMinimapCollectorBar then
            where = "OneForAll"
        elseif type(_G._EBS_AddonVisible) == "table" and _G._EBS_AddonVisible[button] ~= nil then
            where = "EllesmereUI"
        else
            where = parent and parent.GetName and parent:GetName() or "collector"
        end
    end
    local state = button:IsVisible() and "visible" or button:IsShown() and "parent hidden" or "hidden"
    return (launcher.wanted and "on" or "off").." ("..where..", "..state..")"
end

app.onLoad(launcher.refresh)
-- The game can create its minimap after PLAYER_LOGIN. Also pick up a new
-- minimap shape after zoning without touching a collector's layout.
app.on("PLAYER_ENTERING_WORLD", launcher.refresh)
