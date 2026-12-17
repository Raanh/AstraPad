local _, app = ...
local options, view = app.Options, app.OptionsView
local integration = { page=1, index=1 }
app.Integration = integration

local function ready()
    return app.active and not InCombatLockdown() and app.Crossbar.enabled
        and app.Crossbar.state().mode == "none" and not app.Crossbar.editorShown()
        and not app.CrossbarEdit.active and not options.moving
end

local function settingsShown()
    return SettingsPanel and SettingsPanel:IsShown()
end

-- The minimap, slash commands and compartment never dismiss Blizzard's
-- Settings or queue a controller menu behind it.
function integration.launch(page, index)
    if not app.active then return app.say(app.blocked or "Waiting for login.") end
    if settingsShown() then return app.say("Close Options before opening the controller menu.") end
    if options.open and not page then return options.close() end
    if not ready() then return app.say("Finish combat or editing and release the triggers first.") end
    if options.open then options.tab(page) else options.toggle(page) end
    if index and options.open then
        options.select(index)
        options.input("accept")
    end
end

function AstraPad_OnAddonCompartmentClick(_, button)
    integration.launch(button == "RightButton" and 2 or nil)
end

-- Only our own canvas listens for visibility changes. It never uses the
-- standalone menu's tab handlers, which manage key claims and party previews.
local function clearRequest()
    integration.pending, integration.confirm = nil, false
end

local function draw(message)
    local pending = integration.pending
    if InCombatLockdown() then
        message = "Finish combat before changing these settings."
    elseif pending then
        message = "Close Options normally to "..pending.action..". Switching categories cancels."
    elseif integration.confirm then
        message = "Click Confirm to reset both positions and sizes. Spells and trigger assignments stay in place."
    end
    view.drawSettings(integration.screen, integration.page, integration.index, integration.confirm,
        message, pending ~= nil or integration.confirm)
end

local function selectTab(page)
    if not integration.canvas:IsVisible() or not settingsShown() then return end
    clearRequest()
    integration.page, integration.index = page, 1
    draw()
end

function integration.refreshLabels()
    if settingsShown() and integration.canvas and integration.canvas:IsVisible() then draw() end
end

local function canEdit()
    if not integration.canvas:IsVisible() or not settingsShown() then return false end
    if ready() then return true end
    clearRequest()
    draw("Finish editing and release the triggers before making changes.")
    return false
end

local function request(index, action)
    integration.pending = { page=integration.page, index=index, action=action }
    draw()
end

local function controller()
    if not canEdit() then return end
    if integration.pending or integration.confirm then
        clearRequest()
        draw()
    else
        request(nil, "open the controller menu")
    end
end

local function interact(index, delta)
    if not canEdit() then return end
    local row = options.pages[integration.page][index]
    if not row or (delta and not row.key) then return end
    local confirmed = integration.confirm
    clearRequest()
    integration.index = index
    if row.move then
        return request(index, row.move == "xhb" and "move the hotbar" or "move the party frames")
    elseif row.reset then
        if confirmed then
            options.resetLayout("party")
            options.resetLayout("xhb")
        else
            integration.confirm = true
        end
    else
        options.adjustRow(row, delta or 1)
    end
    draw()
end

local function onShow()
    clearRequest()
    integration.screen.fit()
    draw()
end

-- Only sessions explicitly opened from our AddOns canvas have a parent
-- page. Reopen it through the public Settings API after releasing the pad.
local function returnToCategory()
    if not ready() or options.open or settingsShown() or not integration.category then return end
    if GamepadRadial and GamepadRadial:IsShown() then return end
    if not Settings or type(Settings.OpenToCategory) ~= "function" then return end
    local id = app.ask(integration.category.GetID, integration.category)
    if id then pcall(Settings.OpenToCategory, id) end
end

local function onHide(panel)
    integration.confirm = false
    local queued = integration.pending
    if not queued then return end
    -- A category change detaches the canvas. On a normal close the whole
    -- Settings panel hides, leaving its canvas parented but no longer visible.
    C_Timer.After(0, function()
        if integration.pending ~= queued then return end
        clearRequest()
        if settingsShown() or not panel:GetParent() or panel:IsVisible() or not ready() then return end
        integration.launch(queued.page, queued.index)
        if options.open then
            options.onBack = returnToCategory
            view.draw()
        end
    end)
end

local function register()
    if integration.category or not Settings or not Settings.RegisterCanvasLayoutCategory
        or not Settings.RegisterAddOnCategory then return end
    local panel = CreateFrame("Frame")
    panel:Hide()
    integration.canvas = panel
    integration.screen = view.buildSettings(panel,selectTab,interact,controller)
    panel:SetScript("OnShow",onShow)
    panel:SetScript("OnHide",onHide)
    integration.category = Settings.RegisterCanvasLayoutCategory(panel,app.NAME)
    Settings.RegisterAddOnCategory(integration.category)
end

app.onLoad(register)
app.on("PLAYER_REGEN_DISABLED",function()
    clearRequest()
    if integration.canvas and integration.canvas:IsVisible() then draw() end
end)
app.on("PLAYER_REGEN_ENABLED",function()
    if integration.canvas and integration.canvas:IsVisible() then draw() end
end)
app.on("PLAYER_LEAVING_WORLD",clearRequest)
