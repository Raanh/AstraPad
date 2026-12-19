local _, app = ...
local options = { open = false, page = 1, index = 1, buttons = {} }
app.Options = options
local bar, view, party = app.Crossbar, app.CrossbarView, app.PartyList
local setting, store = app.setting, app.store

local function choices(key, label, values, apply, hint)
    return { key=key, label=label, values=values, apply=apply, hint=hint }
end
local function number(key, label, lo, hi, step, unit, apply, hint)
    return { key=key, label=label, min=lo, max=hi, step=step, unit=unit, apply=apply, hint=hint }
end
local function toggle(key, label, hint)
    return { key=key, label=label, boolean=true, apply="hotbar", hint=hint }
end
local routes = {}
for set = 1, bar.SETS do
    routes[#routes+1] = {set.."L", "Set "..set.."  /  Left"}
    routes[#routes+1] = {set.."R", "Set "..set.."  /  Right"}
end
routes[#routes+1] = {"X1", "Extra 1"}
routes[#routes+1] = {"X2", "Extra 2"}
options.routes = routes
local function route(key, label)
    return choices(key, label, routes, "inputs", "Each choice opens eight existing slots. Assigning the same bar twice shares its spells.")
end
local function partyToggle(key, label)
    return {key=key, label=label, boolean=true, apply="party"}
end
local function scale(prefix, label)
    return number(prefix.."Scale", label, 60, 180, 5, "%", "scale", "Scales the entire frame. Use Move for precise placement.")
end
local function formRoute(key, label, inherit, hint)
    local sets = {{0, inherit}}
    for i = 1, bar.SETS do sets[#sets+1] = {i, "Set "..i} end
    local row = choices(key, label, sets, "inputs", hint)
    row.form = true
    return row
end
local pageHint = "Use /apad status to check the page for a stance. Manual keeps your {PADRSHOULDER} choice."
options.pages = {
    { title="Hotbar",
        choices("style", "Visual style", {{"modern","Follow EUI"},{"xiv","Starlight"}}, "theme",
            "Starlight adds illuminated frames and controller glyphs. The default style follows EllesmereUI when available."),
        choices("buttonHints", "Controller labels", {
            {"auto","Auto"}, {"letters","Xbox"}, {"shapes","PlayStation"},
            {"nintendo","Nintendo"}, {"generic","Generic"},
        }, "labels"),
        number("xhbButton", "Button size", 28, 64, 2, " px", "hotbar"),
        number("xhbButtonGap", "Button spacing", 0, 16, 1, " px", "hotbar"),
        number("xhbFadeInactive", "Inactive fade", 0, 90, 5, "%", "hotbar", "Dim the side you are not holding. Higher values make it fainter."),
        toggle("xhbGuide", "Button hints"),
        toggle("xhbCooldownText", "Cooldown text"),
        toggle("xhbShowTop", "Always show double-tap bar", "Double-taps still work when the upper bar is hidden."),
        choices("xhbClassWheels", "Class wheels", {{true,"AstraPad icons"},{false,"WoW default"}}, "hotbar",
            "AstraPad shows class shortcuts and places WoW’s wheels above the visible bars. WoW handles selection and casting."),
    },
    { title="Triggers",
        route("xhbWXL", "Double-tap {PADLTRIGGER}"),
        route("xhbWXR", "Double-tap {PADRTRIGGER}"),
        route("xhbLRBar", "Hold {PADLTRIGGER}, then {PADRTRIGGER}"),
        route("xhbRLBar", "Hold {PADRTRIGGER}, then {PADLTRIGGER}"),
        choices("xhbDoubleLayout", "Double-tap layout", {{"line","Single line"},{"cross","Xross"}}, "hotbar",
            "Arrange both double-tap bars in a single row or in button diamonds. Spells and visual style stay the same."),
        choices("xhbWX8", "Double-tap buttons", {{true,"All eight"},{false,"Face only"}}, "inputs",
            "All eight includes the D-pad. Face only uses the four action buttons."),
        number("xhbTapTicks", "Double-tap window", 2, 5, 1, " checks", "inputs",
            "A higher value allows more time between presses. Hold the second press."),
        {key="xhbWXOnce", label="Return after one action", boolean=true, apply="inputs",
            hint="After one double-tap action, return to the main side even while the trigger is held."},
    },
    { title="Party",
        choices("partyOrder", "Party order", {{"group","Group order"},{"roles","Tank first"},{"self","Me first"}}, "order"),
        {key="navConfirm", label="{PAD1} to confirm target", boolean=true, apply="confirm",
            hint="With a teammate selected, {PAD1} targets them instead of jumping. {PADLSHOULDER} + D-pad right always confirms. {PADLSHOULDER} + {PAD1} targets you."},
        choices("partyShape", "Frame shape", {{"rows","Rows"},{"square","Square"}}, "dimensions",
            "Stack square health frames in D-pad order. Switching back to Rows restores your row width and height."),
        number("partySquareSize", "Square size", 72, 100, 4, " px", "dimensions",
            "Sets both sides of each frame when Frame shape is Square. Party scale resizes the whole list."),
        number("partyWidth", "Row width", 220, 380, 4, " px", "dimensions",
            "Sets the width when Frame shape is Rows."),
        number("partyHeight", "Row height", 36, 64, 2, " px", "dimensions",
            "Sets the height when Frame shape is Rows."),
        number("partySpacing", "Row gap", 40, 64, 2, " px", "dimensions",
            "Leave extra space between party rows. The gap stays the same when you change frame height."),
        choices("partyHealth", "Health display", {{"percent","Percent"},{"value","Value"}}, "party"),
        choices("partyFill", "Health color", {{"class","Class"},{"accent","Accent"},{"dark","Dark"}}, "party",
            "Choose a health bar color for AstraPad, Starlight or your EllesmereUI look."),
        choices("partyPower", "Power bars", {{"all","All"},{"mana","Mana only"},{"none","Hidden"}}, "party"),
        partyToggle("partyJob","Party icons"),
        partyToggle("partyCasts","Cast bars"),
        choices("partyStatuses", "Status effects", {{"all","All"},{"debuffs","Debuffs"},{"buffs","Buffs"},{"none","Hidden"}}, "party",
            "Choose which icons to show beside each frame. All shows both groups with the filters below."),
        choices("partyBuffFilter", "Buffs", {{"mine","My buffs"},{"hots","My HoTs"},{"all","Everyone"}}, "party",
            "My HoTs shows supported healing spells you cast that heal over time. Everyone includes buffs from other players."),
        choices("partyDispellable", "Debuffs", {{false,"All debuffs"},{true,"I can dispel"}}, "party",
            "Show only harmful effects that WoW marks as dispellable by your character. Set Status effects to All or Debuffs."),
        choices("softColor", "Soft target outline", {{"gold","Gold"},{"accent","Accent"},{"white","White"}}, "party",
            "Highlights the teammate you selected with the D-pad in every visual style."),
    },
    { title="Layout",
        {move="xhb", label="Move hotbar"},
        scale("xhb","Hotbar scale"),
        {move="party", label="Move party frames"},
        scale("party","Party scale"),
        {key="minimapButton", label="Minimap button", boolean=true, apply="minimap",
            hint="Left-click for options or right-click for triggers. Minimap addons may group this button."},
        number("menuScale", "Menu size", 50, 100, 5, "%", "menu",
            "Resize the compass from 50% to 100%. The default is 65%. The hotbar and party frames keep their sizes."),
        choices("guideMode", "Gamepad guide", {{"astrapad","AstraPad"},{"native","WoW"},{"off","Off"}}, "guide",
            "Upper-left controls change as you hold buttons. WoW restores the game's legend setting. Off hides both guides."),
        number("xhbXrossScale", "Xross size", 60, 100, 5, "%", "hotbar",
            "Sizes the upper diamonds relative to the main buttons. Choose Xross under Triggers."),
        number("xhbXrossSpread", "Xross spread", 0, 180, 5, " px", "hotbar",
            "Move the upper diamonds outward. Face only keeps the outer position. The single line stays unchanged."),
        {reset=true, label="Reset layout", hint="Restore positions, scales, party dimensions and spacing. Keep party order, menu size and spells."},
    },
    { title="Forms",
        {key="xhbForms", label="Switch sets automatically", boolean=true, apply="inputs",
            hint="Temporarily use the selected set during a form, stance or stealth. {PADRSHOULDER} overrides it until the next page change."},
        formRoute("xhbStealthSet", "Stealth / Prowl", "Follow page",
            "A set here overrides form pages while stealthed. Follow page keeps their rules."),
        formRoute("xhbForm1", "Form page 1", "Manual", "Usually Cat Form or Rogue Stealth. Manual keeps your {PADRSHOULDER} choice."),
        formRoute("xhbForm2", "Form page 2", "Manual", pageHint),
        formRoute("xhbForm3", "Form page 3", "Manual", "Includes Bear and Dire Bear Form. Manual keeps your {PADRSHOULDER} choice."),
        formRoute("xhbForm4", "Form page 4", "Manual", pageHint),
    }
}

function options.row()
    return options.pages[options.page][options.index]
end

local function find(row)
    for i, pair in ipairs(row.values) do
        if pair[1] == setting(row.key) then return i end
    end
    return 1
end

function options.label(row)
    return app.Pad.prompt(row.label)
end

function options.value(row, confirm)
    if row.move then
        return string.format("%d, %d", setting(row.move.."X"), setting(row.move.."Y"))
    end
    if row.reset then
        if confirm == nil then confirm = options.confirm end
        return confirm and "Confirm" or "Restore"
    end
    if row.key == "style" and app.Theme.modern() and not app.Theme.detected and not app.Theme.linked then
        return "AstraPad"
    end
    if row.key == "buttonHints" and not app.Pad.HINT_STYLES[setting(row.key)] then
        local style = app.Pad.style()
        return "Auto ("..(style=="Shapes" and "PS" or app.Pad.STYLE_NAMES[style])..")"
    end
    if row.key == "partySpacing" then return party.rowGap()..row.unit end
    if row.values then return row.values[find(row)][2] end
    if row.boolean then return setting(row.key) and "On" or "Off" end
    return tostring(setting(row.key))..row.unit
end

function options.hint(row)
    local embedded = row ~= nil
    row = row or options.row()
    if not embedded and options.confirm then return app.Pad.prompt("Press {PAD1} or click Confirm to reset the layout. {PAD2} cancels.") end
    if row.key == "buttonHints" then
        return app.Pad.labelStatus()..app.Pad.prompt("    {PAD1} selects, {PAD2} goes back. Labels only. Your bindings stay the same.")
    end
    if row.key == "style" and app.Theme.modern() then
        return "Hotbar and editor   "..app.Theme.title().."     /     Party   "..app.Theme.title("party")
    end
    if row.key == "partyOrder" then
        local mode = setting("partyOrder")
        if mode == "self" then return "You, then tanks, healers and DPS. Unassigned roles go last. The D-pad follows these rows." end
        if mode == "roles" then return "Tanks, healers, then DPS, including you by role. Unassigned roles go last. The D-pad follows these rows." end
        return "You, then teammates in WoW group order. Choose Tank first or Me first for role sorting."
    end
    if row.form then
        local set = setting(row.key)
        if type(set) == "number" and set > 0 and (set > bar.NATIVE_SETS or not bar.slotMap().native) then
            return app.Pad.prompt(row.hint).." Editing also changes keyboard slots."
        end
        return app.Pad.prompt(row.hint)
    end
    if row.values == routes then
        local dest = setting(row.key)
        local shared = not bar.slotMap().native or (tonumber(dest:sub(1,1)) or 0) > bar.NATIVE_SETS
        if shared then return "Shared keyboard slots. Routing does not move spells. Editing this bar also changes those slots." end
    end
    if row.move and embedded then return "Choose Move, then close Options to drag or use the D-pad." end
    if row.move then return app.Pad.prompt("Open to drag with the mouse or move with the D-pad. {PADLSHOULDER} and {PADRSHOULDER} adjust the scale.") end
    if row.hint then return app.Pad.prompt(row.hint) end
    if embedded then return "Use the arrows or scroll to adjust. Changes are saved for this character." end
    if options.page == 3 and party.testing then return "Showing a sample party. Close options to return to play." end
    return app.Pad.prompt("Changes are saved for this character. {PAD4} restores the selected setting.")
end

local function draw()
    if options.open then app.OptionsView.draw() end
end

local function syncPreview()
    local preview = options.open and (options.page == 3 or options.page == 4) and not IsInGroup()
    if preview and not party.testing then
        party.preview(true)
        options.ownsPreview = party.testing
    elseif not preview and options.ownsPreview then
        options.ownsPreview = nil
        if party.testing and not IsInGroup() then party.preview(false) end
    end
end

function options.tab(index)
    if not options.open or options.moving or InCombatLockdown() then return end
    options.page = (index-1) % #options.pages + 1
    options.index, options.confirm = 1, nil
    syncPreview()
    draw()
end

local function clamp(value, lo, hi)
    return math.max(lo, math.min(hi, value))
end

-- Layout offsets use the same normalized 1080-unit screen as existing commands.
-- Compute the mover's rectangle from the anchor, even for an invisible party.
function options.rect(prefix)
    local frame = app.Layout.frames[prefix]
    local scale = setting(prefix.."Scale") / 100
    local w, h = frame:GetWidth()*scale, frame:GetHeight()*scale
    local side = app.Layout.SIDES[setting(prefix.."At")]
    local x = (app.Layout.width()-w)*(side[1]+1)/2
    local y = (app.Layout.SCREEN-h)*(side[2]+1)/2
    return x, y, w, h
end

local function position(prefix, x, y)
    local left, bottom, w, h = options.rect(prefix)
    local function limit(n, base, span)
        return clamp(math.floor(n+0.5), math.ceil(math.min(span,0)-base), math.floor(math.max(span,0)-base))
    end
    store(prefix.."X", limit(x, left, app.Layout.width()-w))
    store(prefix.."Y", limit(y, bottom, app.Layout.SCREEN-h))
    app.Layout.place(app.Layout.frames[prefix], prefix)
    if prefix == "party" then
        app.TargetBar.align(party.holder, "LEFT")
        party.placeStatuses()
    end
end

local function redrawLayout(prefix)
    position(prefix, setting(prefix.."X"), setting(prefix.."Y"))
    if prefix == "party" then party.layout() else view.refresh() end
end

local layoutKeys = {xhb={"X","Y","Scale"}, party={"X","Y","Scale","Shape","SquareSize","Width","Height","Spacing"}}

function options.resetLayout(prefix)
    if InCombatLockdown() then return end
    for _, key in ipairs(layoutKeys[prefix]) do store(prefix..key, app.DEFAULTS[prefix..key]) end
    if prefix == "party" then party.layout() else view.refresh() end
end

local function beginMove(prefix)
    options.moving = prefix
    options.fine = false
    options.before = {}
    for _, key in ipairs(layoutKeys[prefix]) do options.before[key] = setting(prefix..key) end
    redrawLayout(prefix)
    draw()
end

function options.drag(x, y)
    if not options.moving or InCombatLockdown() then return end
    position(options.moving, x, y)
    draw()
end

function options.zoom(step)
    local prefix = options.moving
    if not prefix or InCombatLockdown() then return end
    store(prefix.."Scale", clamp(setting(prefix.."Scale")+step*(options.fine and 1 or 5),60,180))
    redrawLayout(prefix)
    draw()
end

local function endMove(undo)
    local prefix, before = options.moving, options.before
    options.moving, options.before, options.dragging, options.held = nil,nil,nil,nil
    if undo and prefix and before and not InCombatLockdown() then
        for key, value in pairs(before) do store(prefix..key, value) end
        if prefix == "party" then party.layout() else view.refresh() end
    end
    draw()
end

local function apply(row)
    if row.apply == "inputs" then
        bar.refresh()
    elseif row.apply == "labels" then
        app.Pad.refreshHints(true, options)
    elseif row.apply == "theme" then
        app.Theme.refresh(options)
    elseif row.apply == "party" then
        party.restyle()
    elseif row.apply == "order" then
        party.layout()
    elseif row.apply == "confirm" then
        app.PartyNav.updateConfirm()
    elseif row.apply == "guide" then
        app.Guide.refresh()
    elseif row.apply == "dimensions" then
        party.layout()
        -- Clamp against the new holder after the width or height changes.
        position("party", setting("partyX"), setting("partyY"))
    elseif row.apply == "scale" then
        redrawLayout(row.key == "partyScale" and "party" or "xhb")
    elseif row.apply == "minimap" then
        app.Minimap.refresh()
    elseif row.apply == "hotbar" then
        view.refresh()
    end
end

-- The standalone menu and the embedded Settings page share the same values.
function options.setValue(row, value)
    if InCombatLockdown() or options.moving or not row.key then return end
    local key = row.key
    if type(value) ~= type(app.DEFAULTS[key]) then return end
    if row.values then
        local found = false
        for _, pair in ipairs(row.values) do
            if pair[1] == value then found = true break end
        end
        if not found then return end
    elseif row.min then
        value = clamp(math.floor(value+0.5), row.min, row.max)
    end
    if value ~= setting(key) then
        store(key, value)
        apply(row)
    end
    draw()
end

function options.select(index, action)
    if not options.open or options.moving or InCombatLockdown() then return end
    local list = options.pages[options.page]
    local nextIndex = (index-1) % #list + 1
    if nextIndex ~= options.index then options.confirm = nil end
    options.index = nextIndex
    -- Clicking a row selects and activates it in one paint.
    if action then return options.input(action) end
    draw()
end

-- Direction 0 restores the row default. Assignments are references to existing
-- slots only. This module never picks up, places or clears an action.
function options.adjustRow(row, direction)
    if row.move or row.reset then return end
    local key = row.key
    local value = app.DEFAULTS[key]
    if direction ~= 0 then
        if row.boolean then
            value = not setting(key)
        elseif row.values then
            value = row.values[(find(row)-1+direction) % #row.values+1][1]
        else
            value = clamp(setting(key)+direction*row.step, row.min, row.max)
        end
    end
    options.setValue(row, value)
end

function options.adjust(direction)
    if not options.open or options.moving or InCombatLockdown() then return end
    options.adjustRow(options.row(), direction)
end

local directions = {up={0,1}, down={0,-1}, left={-1,0}, right={1,0}}
function options.input(action)
    if not options.open or InCombatLockdown() then return end
    local prefix = options.moving
    if prefix then
        local delta = directions[action]
        local stride = options.fine and 1 or 10
        if delta then
            options.drag(setting(prefix.."X")+stride*delta[1],setting(prefix.."Y")+stride*delta[2])
        elseif action == "prev" or action == "next" then
            options.zoom(action == "prev" and -1 or 1)
        elseif action == "fine" then
            options.fine = not options.fine
            draw()
        elseif action == "default" then
            options.resetLayout(prefix)
            draw()
        elseif action == "accept" or action == "cancel" then
            endMove(action == "cancel")
        end
        return
    end
    if action == "prev" or action == "next" then
        options.tab(options.page + (action == "next" and 1 or -1))
    elseif action == "up" or action == "down" then
        options.select(options.index + (action == "up" and -1 or 1))
    elseif action == "cancel" then
        if options.confirm then
            options.confirm = nil
            draw()
        else
            local back = options.onBack
            options.close()
            if back then back() end
        end
    elseif action == "left" or action == "right" or action == "default" then
        options.adjust(action == "default" and 0 or action == "left" and -1 or 1)
    elseif action == "accept" then
        local row = options.row()
        if row.move then
            beginMove(row.move)
        elseif row.reset then
            if options.confirm then
                options.resetLayout("party")
                options.resetLayout("xhb")
                options.confirm = nil
            else
                options.confirm = true
            end
            draw()
        else
            options.adjust(1)
        end
    end
end

local mapping = {
    PADDUP="up", PADDDOWN="down", PADDLEFT="left", PADDRIGHT="right",
    PADLSHOULDER="prev", PADRSHOULDER="next", PAD1="accept", PAD2="back",
    PAD3="fine", PAD4="default", PADBACK="cancel", PADLTRIGGER="block", PADRTRIGGER="block",
}
local function button(action)
    local name = "AstraPadOption_"..action
    if options.buttons[action] then return name end
    local b = CreateFrame("Button", name, UIParent)
    options.buttons[action] = b
    b:RegisterForClicks("AnyDown", "AnyUp")
    b:SetScript("OnClick", function(_, _, down)
        -- Retain the binding until B comes up. A release left over from
        -- dismissing another menu must not dismiss this one as well.
        if action == "back" then
            if down then
                options.backPressed = options.open
            elseif options.backPressed then
                options.backPressed = nil
                options.input("cancel")
            end
            return
        end
        if down == false then
            if options.held == action then options.held = nil end
            return
        end
        options.input(action)
        if options.moving and down and (directions[action] or action=="prev" or action=="next") then
            options.held, options.repeatAt, options.repeatEnd = action, GetTime()+0.38, GetTime()+3
        end
    end)
    return name
end

function options.close()
    if not options.open then return end
    options.open, options.confirm, options.held = false,nil,nil
    options.backPressed, options.onBack = nil, nil
    options.moving, options.before, options.dragging = nil,nil,nil
    app.OptionsView.hide()
    app.Binds.release("xhb-options")
    if InCombatLockdown() then
        options.ownsPreview = nil -- the party module defers its own preview cleanup
    else
        syncPreview()
    end
end

function options.toggle(page)
    if options.open then return options.close() end
    if InCombatLockdown() then return app.say("Options are available outside combat.") end
    if not bar.enabled or bar.state().mode ~= "none" or bar.editorShown() or app.CrossbarEdit.active then
        return app.say("Release the triggers and close the hotbar editor before opening options.")
    end
    if SettingsPanel and SettingsPanel:IsShown() then return app.Integration.launch(page) end
    app.Theme.checkLook()
    local keys = { ESCAPE=button("cancel") }
    for key, action in pairs(mapping) do
        local name = button(action)
        for _, variant in ipairs(app.Pad.allVariants(key)) do keys[variant] = name end
    end
    options.open = true
    options.tab(page or options.page)
    app.Binds.claim("xhb-options", keys, false, true, false, true)
end

app.on("PLAYER_REGEN_DISABLED", options.close)
app.on("PLAYER_LEAVING_WORLD", options.close)
