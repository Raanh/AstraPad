-- Controller hotbar editing adapted from XIV Forever (see LICENSE).
-- Skin only AstraPad's own widgets. The spellbook and game menus retain their look.
local _, xiv = ...

local edit = {}
xiv.CrossbarEdit = edit

edit.DIM = 0.2
edit.WINDOW_W = 10.5
edit.WINDOW_H = 3.3
edit.WINDOW_RISE = 0.6
edit.TITLE_FONT = 0.42
edit.PROMPT_FONT = 0.31
edit.NAME_FONT = 0.36
edit.FOOT_FONT = 0.3
edit.GLYPH = 0.42
edit.ICON = 0.66
edit.DIALOG_W = 7.4
edit.DIALOG_H = 2.5
edit.BUTTON_W = 2.6
edit.BUTTON_H = 0.72
edit.EDIT_W = 1.49
edit.EDIT_H = 0.87
edit.EDIT_Y = 0.15
edit.EDIT_GLYPH = 0.38
edit.EDIT_FONT = 0.33
edit.EDIT_BOX = { 0, 0, 0, 0.72 }
edit.BOX_MARGIN = 0.047
edit.SHADE = { 0.02, 0.03, 0.05, 0.78 }
edit.BAND = { 0.1, 0.3, 0.74, 0.86 }
edit.TEXTURES = xiv.MEDIA .. "Textures\\Menu\\"
edit.BAND_MASK = edit.TEXTURES .. "BandMask"
edit.FADE = 1.6
edit.TEXT = { 1, 1, 1 }
edit.SOFT = { 0.85, 0.92, 1 }
edit.STAGE_ONE = "Hold a trigger and press a slot button\nto choose an action."
edit.STAGE_TWO = "Choose another slot to move or swap.\nChoose the same slot to remove this action."
edit.STAGE_PLACE = "Hold a trigger and press a slot button\nto place this action."
edit.active = false
edit.source = nil
edit.outside = nil
edit.dialog = nil
edit.strata = nil

local crossbar = xiv.Crossbar
local view = xiv.CrossbarView

function edit.actionFor(mode, index)
    local header = crossbar.header
    local form = header:GetAttribute("xiv-formset") or 0
    local set = form > 0 and form or (header:GetAttribute("xiv-set") or 1)
    if mode == "L" or mode == "R" then
        return header:GetAttribute("xiv-slot-" .. set .. mode .. "-" .. index)
    end
    local step = header:GetAttribute("xiv-ex-" .. mode .. "-cycle")
    if step then
        local cycled = (set - 1 + step) % crossbar.SETS + 1
        local side = header:GetAttribute("xiv-ex-" .. mode .. "-side") or "L"
        return header:GetAttribute("xiv-slot-" .. cycled .. side .. "-" .. index)
    end
    return header:GetAttribute("xiv-ex-" .. mode .. "-" .. index)
end

local function held()
    local mode = crossbar.state().mode
    return mode ~= "none" and mode ~= "PICK"
end

-- WoW's spellbook has separate prompts. X enters binding mode with a spell.
-- Y normally opens the native slot editor directly. Only replace that Y when
-- the spellbook footer owns input, never on a talent tab or in another menu.
local function bookFocused()
    local panel = rawget(_G, "PlayerSpellsFrame")
    local page = panel and panel.SpellBookFrame
    local footer = panel and panel.spellsFrameFooter
    if not (page and page:IsVisible() and footer and footer.isShown) then return false end
    local controls = GamepadMode and GamepadMode.FrameControlsManager
    local focus = controls and controls.focusedFrame
    if focus and focus ~= panel and focus ~= page then return false end
    if controls and controls.IsFrameSuspended and controls:IsFrameSuspended() then return false end
    return not crossbar.editorShown()
end

function edit.bookReady()
    return crossbar.enabled and not (xiv.Options and xiv.Options.open) and not InCombatLockdown() and xiv.setting("xhbEdit")
        and not xiv.setting("xhbLock") and bookFocused()
end

local function bookEditBinding()
    -- Binds clears editOwner before each update and securely on entering combat.
    if not edit.active and edit.bookReady() then
        local key = GAMEPAD_FACE_TOP or "PAD4"
        SetOverrideBindingClick(xiv.Binds.editOwner, true, key, "AstraPadBookEdit", "LeftButton")
        xiv.Binds.stepped[key] = nil
    end
end

local function claimKeys()
    local back = edit.outside and edit.outside.back
    local keys = {}
    if edit.fromBook then
        -- Bare slot buttons must not cast or bind a different spell in the
        -- window behind the editor. A held trigger overrides these as usual.
        for _, key in ipairs(xiv.Pad.SLOT_KEYS) do keys[key] = "AstraPadEditIdle" end
    end
    if edit.dialog then
        keys.PAD1 = "AstraPadEditConfirm"
        keys.PAD2 = "AstraPadEditCancel"
        keys.PADDLEFT = "AstraPadEditLeft"
        keys.PADDRIGHT = "AstraPadEditRight"
    else
        keys.PAD2 = "AstraPadEditCancel"
        if xiv.Options and not edit.fromBook and not edit.outside then
            keys.PAD4 = "AstraPadEditOptions"
        end
    end
    if xiv.Pad.EDIT_KEY ~= "" then
        keys[xiv.Pad.EDIT_KEY] = "AstraPadEditKey"
    end
    keys.ESCAPE = "AstraPadEditKey"
    -- While the native assignment frame is waiting for its Back click, let
    -- it handle that click. Afterwards our prompt must win over the spellbook.
    if not back and xiv.Pad.SET_KEY and xiv.Pad.SET_KEY ~= "" and xiv.setting("xhbSetChange") then
        keys[xiv.Pad.SET_KEY] = "AstraPadSetKey"
    end
    -- Both claims must be installed before the held bar is reapplied.
    xiv.Binds.setClaim("xhb-edit", keys, false, true, false, not back)

    local triggers = {}
    for _, key in ipairs(xiv.Pad.allVariants(xiv.Pad.LEFT_TRIGGER)) do
        triggers[key] = back or "AstraPadTriggerL"
    end
    for _, key in ipairs(xiv.Pad.allVariants(xiv.Pad.RIGHT_TRIGGER)) do
        triggers[key] = back or "AstraPadTriggerR"
    end
    xiv.Binds.claim("xhb-edit-triggers", triggers, false, true, false, true)
end

local function showGameEditor()
    local outside = edit.outside
    if outside and outside.back then
        outside.back = nil
        outside.editor:SetAlpha(outside.alpha)
    end
end

local function apply()
    SecureHandlerExecute(crossbar.header, [[self:RunAttribute("xiv-apply")]])
end

-- Normal action buttons mark a trigger as used in their secure click handler.
-- Editor buttons bypass that handler. A quick move must not arm a double tap.
local function usedTrigger()
    local header = crossbar.header
    header:SetAttribute("xiv-used-L", 1)
    header:SetAttribute("xiv-used-R", 1)
    header:SetAttribute("xiv-armed-L", nil)
    header:SetAttribute("xiv-armed-R", nil)
end

function edit.start(fromBook)
    if edit.active or (xiv.Options and xiv.Options.open) or InCombatLockdown() or not crossbar.enabled or not xiv.setting("xhbEdit") then
        return false
    end
    if xiv.setting("xhbLock") then
        xiv.say("the cross hotbar is locked. Unlock it to edit.")
        return false
    end
    edit.active = true
    edit.fromBook = fromBook == true
    edit.source, edit.selected = nil, nil
    edit.outside = nil
    edit.dialog = nil
    xiv.Log.add("edit", "start")
    usedTrigger()
    crossbar.header:SetAttribute("xiv-editing", 1)
    claimKeys()
    edit.refresh()
    return true
end

function edit.stop()
    if not edit.active then
        return
    end
    showGameEditor()
    edit.active = false
    edit.fromBook = false
    edit.source, edit.selected = nil, nil
    edit.outside = nil
    edit.dialog = nil
    xiv.Log.add("edit", "stop")
    if InCombatLockdown() then
        edit.pendingStop = true
    elseif crossbar.header then
        usedTrigger()
        crossbar.header:SetAttribute("xiv-editing", nil)
    end
    xiv.Binds.release("xhb-edit", "xhb-edit-triggers")
    edit.refresh()
end

function edit.toggle()
    if edit.active then
        edit.stop()
    else
        edit.start()
    end
end

-- Shared slots can change independently of this editor. An unknown action
-- must never be treated as an empty destination or as permission to erase.
local empty = {}
local function snapshot(action)
    local kind, id, sub, macro = crossbar.actionInfo(action)
    if kind == nil and not crossbar.hasAction(action) then return empty end
    if not kind or (id == nil and not macro) then return nil end
    return {actionKind = kind, actionID = id, actionSub = sub, macroName = macro}
end

local function same(a, b)
    return a and b and a.actionKind == b.actionKind and a.actionID == b.actionID
        and a.actionSub == b.actionSub and a.macroName == b.macroName
end

local function abortEdit(reason)
    edit.source, edit.selected = nil, nil
    if edit.dialog then
        edit.dialog = nil
        claimKeys()
    end
    xiv.say(reason)
    if edit.active then edit.refresh() end
    view.refreshSlots()
end

local changed = "The hotbar slot changed or could not be read. Choose it again."
local failed = "Could not finish the edit. Check the slots and any action on your cursor."

local function take(action, expected)
    return not InCombatLockdown() and not GetCursorInfo() and expected ~= empty
        and same(snapshot(action), expected) and crossbar.pickup(action)
        and GetCursorInfo() and snapshot(action) == empty
end

-- A successful API call can still be a no-op. Leave the cursor alone until
-- the destination actually changed, including when a pickup hook changed it.
local function put(action, expected)
    if InCombatLockdown() or not GetCursorInfo() or not same(snapshot(action), expected) then return false end
    if not crossbar.place(action) then return false end
    local after = snapshot(action)
    if after and after ~= empty and not same(after, expected) then return after end
end

local function move(from, to, dest)
    local source = edit.selected
    if same(source, dest) then return true end
    if not take(from, source) then return false end
    local placed = put(to, dest)
    if not placed then
        -- Restore a failed move only into a still-empty source. If that
        -- also fails, the player retains the action on the cursor.
        if not same(snapshot(to), source) then put(from, empty) end
        return false
    end
    if not same(placed, source) then return false end
    if dest ~= empty and not same(put(from, empty), dest) then return false end
    return not GetCursorInfo()
end

local function placeOutside(action, dest)
    local outside = edit.outside
    if not pcall(outside.pickup, unpack(outside.params)) or not put(action, dest) then
        abortEdit(failed)
        return
    end
    if GetCursorInfo() then ClearCursor() end
    edit.stop()
    view.refreshSlots()
end

function edit.mouse(slot, pickup)
    if edit.dialog or edit.source or edit.outside then
        abortEdit("Mouse edit skipped. Finish or exit the controller editor before dragging.")
        return
    end
    local dest = snapshot(slot.action)
    if not same(slot, dest) or slot.filled ~= (dest ~= empty) then
        abortEdit(changed)
        return
    end
    if pickup then
        if dest == empty then return end
        if not take(slot.action, dest) then return abortEdit(failed) end
    elseif not put(slot.action, dest) then
        return abortEdit(failed)
    end
    view.refreshSlots()
end

local function ask(action, replace, expected)
    edit.dialog = { action = action, replace = replace, expected = expected, choice = 2 }
    claimKeys()
    edit.refresh()
end

-- Dismiss stale questions promptly, but still recheck on Yes in case
-- another addon changed the slot before the event reached us.
local function validateDialog()
    local dialog = edit.dialog
    if dialog and not dialog.applying and not InCombatLockdown()
        and not same(snapshot(dialog.action), dialog.expected) then
        abortEdit(changed)
    end
end
xiv.on("ACTIONBAR_SLOT_CHANGED", validateDialog)
xiv.on("UPDATE_MACROS", validateDialog)

local function canEdit()
    if not edit.active or InCombatLockdown() then return false end
    if xiv.setting("xhbLock") or not xiv.setting("xhbEdit") then
        edit.stop()
        return false
    end
    if GetCursorInfo() then
        xiv.say("Clear the cursor before editing a hotbar slot.")
        return false
    end
    return true
end

function edit.press(index)
    if edit.dialog or not canEdit() then
        return
    end
    local action = edit.actionFor(crossbar.state().mode, index)
    if not action then
        return
    end
    usedTrigger()
    local dest = snapshot(action)
    if not dest or (edit.source and not same(edit.selected, snapshot(edit.source))) then
        return abortEdit(changed)
    end
    if edit.outside then
        if dest ~= empty then
            ask(action, true, dest)
        else
            placeOutside(action, dest)
        end
        return
    end
    if not edit.source then
        if dest == empty then
            return
        end
        edit.source, edit.selected = action, dest
        edit.refresh()
        return
    end
    if action == edit.source then
        ask(action, false, dest)
        return
    end
    if not move(edit.source, action, dest) then return abortEdit(failed) end
    edit.source, edit.selected = nil, nil
    edit.refresh()
    view.refreshSlots()
end

function edit.confirm()
    if not edit.dialog or not canEdit() then
        return
    end
    if edit.dialog.choice == 1 then
        local dialog = edit.dialog
        if not same(snapshot(dialog.action), dialog.expected) then return abortEdit(changed) end
        -- A native pickup can itself fire ACTIONBAR_SLOT_CHANGED.
        dialog.applying = true
        if dialog.replace then
            placeOutside(dialog.action, dialog.expected)
            return
        end
        if not take(dialog.action, dialog.expected) then return abortEdit(failed) end
        ClearCursor()
        edit.source, edit.selected = nil, nil
        view.refreshSlots()
    end
    edit.dialog = nil
    claimKeys()
    edit.refresh()
end

function edit.cancel()
    if edit.dialog then
        edit.dialog.choice = 2
        edit.confirm()
        return
    end
    if edit.outside then
        edit.stop()
        return
    end
    if edit.source and not held() then
        edit.source, edit.selected = nil, nil
        edit.refresh()
    elseif edit.fromBook and not held() then
        edit.stop()
    end
end

function edit.placeFrom(pickup, params, texture, name)
    if type(pickup) ~= "function" or (params ~= nil and type(params) ~= "table")
        or InCombatLockdown() or edit.outside or edit.source or edit.dialog then
        return false
    end
    if not edit.active and not edit.start() then
        return false
    end
    edit.outside = { pickup = pickup, params = params and {unpack(params)} or {}, texture = texture, name = name }
    xiv.Log.add("edit", "place " .. tostring(name))
    edit.refresh()
    return true
end

function edit.takeGameBind(frame)
    -- Only intercept the game's explicit action assignment, never normal browsing.
    if not xiv.setting("xhbPlaceEdit") or frame.activeMode ~= "BIND_ACTION"
        or not GAMEPAD_FACE_RIGHT or not frame.BindingInfoFrame or InCombatLockdown() then
        return
    end
    local back = string.match(GetBindingAction(GAMEPAD_FACE_RIGHT, true) or "", "^CLICK ([^:]+)")
    local info = frame.BindingInfoFrame
    if not back or not info.ActionIcon or not info.ActionName then return end
    if not edit.placeFrom(frame.pickupFunc, frame.pickupParams, info.ActionIcon:GetTexture(), info.ActionName:GetText()) then
        return
    end
    edit.outside.back = back
    edit.outside.editor = frame
    edit.outside.alpha = frame:GetAlpha()
    frame:SetAlpha(0)
    claimKeys()
end

local RAISE = {
    L = [[self:RunAttribute("xiv-trigger", "L", true)]],
    R = [[self:RunAttribute("xiv-trigger", "R", true)]],
}

local function heldTrigger()
    local pad = C_GamePad and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState()
    local held = pad and pad.buttons
    if not held then
        return nil
    end
    if held[xiv.Pad.index(xiv.Pad.LEFT_TRIGGER) or 0] then
        return "L"
    end
    if held[xiv.Pad.index(xiv.Pad.RIGHT_TRIGGER) or 0] then
        return "R"
    end
    return nil
end

function edit.gameBindEnded()
    local outside = edit.outside
    if not outside or not outside.back then
        return
    end
    showGameEditor()
    if InCombatLockdown() then
        edit.stop()
        return
    end
    local side = heldTrigger()
    if not side then
        edit.stop()
        return
    end
    claimKeys()
    SecureHandlerExecute(crossbar.header, RAISE[side])
end

function edit.choose(step)
    if not edit.dialog then
        return
    end
    local choice = math.max(1, math.min(2, edit.dialog.choice + step))
    if choice == edit.dialog.choice then
        return
    end
    edit.dialog.choice = choice
    edit.refresh()
end

local function button(name, onClick)
    local frame = CreateFrame("Button", name, UIParent)
    frame:RegisterForClicks("AnyDown")
    frame:SetScript("OnClick", onClick)
    return frame
end

for index = 1, crossbar.SLOTS do
    button("AstraPadEdit" .. index, function()
        edit.press(index)
    end)
end
button("AstraPadEditKey", edit.toggle)
button("AstraPadEditOptions", function()
    if not edit.active or held() or edit.fromBook or edit.dialog or edit.source or edit.outside
        or not xiv.Options or InCombatLockdown() then return end
    edit.stop()
    xiv.Options.toggle()
end)
button("AstraPadBookEdit", function()
    if edit.active or not edit.bookReady() then return end
    local page = PlayerSpellsFrame.SpellBookFrame
    if page.HookScript and edit.watchedBook ~= page then
        page:HookScript("OnHide", function()
            if edit.fromBook then edit.stop() end
        end)
        edit.watchedBook = page
    end
    edit.start(true)
end)
button("AstraPadEditIdle", function() end)
button("AstraPadEditCancel", edit.cancel)
button("AstraPadEditConfirm", edit.confirm)
button("AstraPadEditLeft", function()
    edit.choose(-1)
end)
button("AstraPadEditRight", function()
    edit.choose(1)
end)

local look = {}

-- Keep the skin on separate surfaces behind the content. Switching back to
-- The editor can then hide all of a skin's textures and borders as one unit.
local function surface(parent, level)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)
    frame:SetFrameLevel(level)
    frame:Hide()
    return frame
end

local function label(parent, size, color)
    local text = parent:CreateFontString(nil, "OVERLAY")
    text:SetFont(view.FONT_HELP, size, "")
    text:SetTextColor(color[1], color[2], color[3])
    text:SetShadowColor(0, 0.05, 0.2, 1)
    text:SetShadowOffset(1, -1)
    return text
end

local function placeBox(box, parent, x, y, width, height)
    box:ClearAllPoints()
    box:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    box:SetSize(width, height)
end

local function band(parent)
    local pieces = {}
    local color = edit.BAND
    local clear = CreateColor(color[1], color[2], color[3], 0)
    local full = CreateColor(color[1], color[2], color[3], color[4])
    pieces.left = parent:CreateTexture(nil, "BACKGROUND")
    pieces.left:SetColorTexture(1, 1, 1, 1)
    pieces.left:SetGradient("HORIZONTAL", clear, full)
    pieces.middle = parent:CreateTexture(nil, "BACKGROUND")
    pieces.middle:SetColorTexture(color[1], color[2], color[3], color[4])
    pieces.right = parent:CreateTexture(nil, "BACKGROUND")
    pieces.right:SetColorTexture(1, 1, 1, 1)
    pieces.right:SetGradient("HORIZONTAL", full, clear)
    local mask = parent:CreateMaskTexture()
    mask:SetTexture(edit.BAND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(parent)
    pieces.left:AddMaskTexture(mask)
    pieces.middle:AddMaskTexture(mask)
    pieces.right:AddMaskTexture(mask)
    return pieces
end

local function layoutBand(pieces, parent, width, height, fade)
    placeBox(pieces.left, parent, 0, 0, fade, height)
    placeBox(pieces.middle, parent, fade, 0, width - fade * 2, height)
    placeBox(pieces.right, parent, width - fade, 0, fade, height)
end

-- Starlight uses our own controller glyphs. The flat style uses compact key labels.
local sheets = { Letters = "ButtonsXbox", Shapes = "ButtonsPS" }
local cells = { PAD2 = { 80, 40, 40 }, PADBACK = { 108, 120, 108 } }

local function makeGlyph(parent)
    local glyph = { icon = parent:CreateTexture(nil, "OVERLAY"), text = label(parent, 12, edit.TEXT) }
    glyph.cap = parent:CreateTexture(nil, "ARTWORK", nil, 2)
    glyph.cap:SetPoint("CENTER", glyph.text, "CENTER", 0, 0)
    glyph.cap:Hide()
    return glyph
end

local function setGlyph(glyph, key, height, maxWidth)
    local style = xiv.Pad.style()
    local sheet, cell = sheets[style], cells[key]
    glyph.cap:SetShown(look.modern)
    if look.modern then
        glyph.icon:Hide()
        local r, g, b = xiv.Theme.accent()
        glyph.text:SetTextColor(r, g, b)
        glyph.text:SetFont(look.font, height * 0.74, "")
        glyph.text:SetText(xiv.Pad.keyName(key, style))
        glyph.text:Show()
        -- The compact prompt also needs to fit the PlayStation Touchpad label.
        local width, pad = glyph.text:GetStringWidth(), height * 0.5
        if maxWidth and width + pad > maxWidth then
            glyph.text:SetFont(look.font, height * 0.74 * (maxWidth - pad) / width, "")
            width = maxWidth - pad
        end
        glyph.width = math.max(height, width + pad)
        glyph.cap:SetColorTexture(r, g, b, 0.16)
        glyph.cap:SetSize(glyph.width, height)
    elseif sheet and cell then
        glyph.text:Hide()
        glyph.icon:SetTexture(edit.TEXTURES .. sheet)
        glyph.icon:SetTexCoord(cell[1] / 512, (cell[1] + cell[3]) / 512, cell[2] / 256, (cell[2] + 40) / 256)
        glyph.width = height * cell[3] / 40
        glyph.icon:SetSize(glyph.width, height)
        glyph.icon:Show()
    else
        glyph.icon:Hide()
        glyph.text:SetFont(look.font, height * 0.8, "")
        glyph.text:SetTextColor(unpack(edit.TEXT))
        glyph.text:SetText(xiv.Pad.keyName(key, style))
        glyph.text:Show()
        glyph.width = glyph.text:GetStringWidth()
        if maxWidth and glyph.width > maxWidth then
            glyph.text:SetFont(look.font, height * 0.8 * maxWidth / glyph.width, "")
            glyph.width = maxWidth
        end
    end
    return glyph.width
end

local function placeGlyph(glyph, parent, x, cy)
    local region = glyph.icon:IsShown() and glyph.icon or glyph.text
    region:ClearAllPoints()
    region:SetPoint("CENTER", parent, "TOPLEFT", x + glyph.width / 2, -cy)
end

local function footItem(parent)
    return { glyph = makeGlyph(parent), text = label(parent, 12, edit.TEXT) }
end

local function background(parent, color)
    local texture = parent:CreateTexture(nil, "BACKGROUND")
    texture:SetColorTexture(unpack(color))
    return texture
end

local function build()
    if edit.window then
        return
    end
    local root = view.root
    edit.overlay = CreateFrame("Frame", nil, root)
    edit.overlay:SetAllPoints(UIParent)
    edit.overlay:SetFrameLevel(20)
    local shade = edit.overlay:CreateTexture(nil, "BACKGROUND")
    shade:SetAllPoints()
    shade:SetColorTexture(0, 0, 0, edit.DIM)
    edit.overlay:Hide()

    local window = CreateFrame("Frame", nil, root)
    -- Keep the confirmation visible when the bar is close to the top edge.
    if window.SetClampedToScreen then window:SetClampedToScreen(true) end
    window:SetFrameLevel(90)
    window.surface = surface(window, 89)
    window.band = band(window)
    window.title = label(window, 18, edit.TEXT)
    window.title:SetText("Edit Hotbar")
    window.prompt = label(window, 14, edit.SOFT)
    window.prompt:SetJustifyH("CENTER")
    window.prompt:SetSpacing(2)
    window.skin, window.filled = {}, true
    window.icon = window:CreateTexture(nil, "ARTWORK")
    window.icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)
    window.gloss = view.draw.art(window, "ARTWORK", view.FRAME, view.FRAME.frame, 1)
    local mask = window:CreateMaskTexture()
    mask:SetTexture(view.MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(window.gloss)
    window.icon:AddMaskTexture(mask)
    window.iconMask = mask
    window.iconEdge = window:CreateTexture(nil, "ARTWORK", nil, -1)
    window.iconEdge:SetColorTexture(0.02, 0.03, 0.05, 1)
    window.iconEdge:SetPoint("TOPLEFT", window.icon, "TOPLEFT", -1, 1)
    window.iconEdge:SetPoint("BOTTOMRIGHT", window.icon, "BOTTOMRIGHT", 1, -1)
    window.iconEdge:Hide()
    window.name = label(window, 15, edit.TEXT)
    window.foot = window:CreateTexture(nil, "ARTWORK")
    window.foot:SetColorTexture(unpack(edit.SHADE))
    window.items = { footItem(window), footItem(window) }
    window:Hide()
    edit.window = window

    local dialog = CreateFrame("Frame", nil, window)
    dialog:SetFrameLevel(100)
    dialog.surface = surface(dialog, 98)
    dialog.frame = background(dialog, { 0.035, 0.06, 0.1, 0.99 })
    dialog.frame:SetAllPoints()
    dialog.text = label(dialog, 15, edit.TEXT)
    dialog.hint = label(dialog, 12, edit.SOFT)
    dialog.buttons = {}
    for index, word in ipairs({ "Yes", "No" }) do
        local choice = {}
        choice.surface = surface(dialog, 99)
        choice.art = dialog:CreateTexture(nil, "ARTWORK")
        choice.text = label(dialog, 14, edit.TEXT)
        choice.text:SetText(word)
        dialog.buttons[index] = choice
    end
    dialog:Hide()
    edit.dialogFrame = dialog

    local prompt = CreateFrame("Frame", nil, view.main)
    prompt:SetFrameLevel(60)
    prompt.surface = surface(prompt, 59)
    prompt.box = background(prompt, edit.EDIT_BOX)
    prompt.glyph = makeGlyph(prompt)
    prompt.text = label(prompt, 11, edit.TEXT)
    prompt.text:SetText("Edit")
    prompt:Hide()
    edit.prompt = prompt
end

local function style()
    local theme = xiv.Theme
    local modern = theme and theme.modern() or false
    local key = modern and theme.skinKey() or "xiv"
    if key == look.key then return end
    look.key, look.modern = key, modern
    look.font = modern and theme.font(view.FONT_HELP) or view.FONT_HELP
    look.framed = key == "classic" or key == "blizzard"

    local window, dialog, prompt = edit.window, edit.dialogFrame, edit.prompt
    for _, piece in pairs(window.band) do piece:SetShown(not modern) end
    prompt.box:SetShown(not modern)
    prompt.surface:SetShown(modern)
    dialog.frame:SetShown(not modern)
    dialog.surface:SetShown(modern)
    for _, choice in ipairs(dialog.buttons) do
        choice.art:SetShown(not modern)
        choice.surface:SetShown(modern)
        choice.highlighted = nil
    end
    if modern then
        theme.panel(window.surface)
        theme.panel(dialog.surface)
        theme.panel(prompt.surface)
        window.title:SetTextColor(theme.accent())
        window.prompt:SetTextColor(0.85, 0.87, 0.9)
        dialog.hint:SetTextColor(0.85, 0.87, 0.9)
        local r, g, b = theme.accent()
        window.foot:SetColorTexture(r, g, b, 0.32)
    else
        window.title:SetTextColor(unpack(edit.TEXT))
        window.prompt:SetTextColor(unpack(edit.SOFT))
        dialog.hint:SetTextColor(unpack(edit.SOFT))
        window.foot:SetColorTexture(unpack(edit.SHADE))
    end
end

local function layoutFoot(window, s, width, height)
    local list = {}
    if not (look.modern and edit.dialog) then
        if (edit.source or edit.outside or edit.fromBook) and not held() then
            list[#list + 1] = { key = "PAD2", word = (edit.source or edit.outside) and "Cancel" or "Back" }
        elseif xiv.Options and not held() then
            list[#list + 1] = { key = "PAD4", word = "Options" }
        end
        list[#list + 1] = { key = xiv.Pad.EDIT_KEY, word = "Exit" }
    end
    local glyph = s * edit.GLYPH
    local space = s * (look.modern and 0.17 or 0.1)
    local total = 0
    for index, item in ipairs(window.items) do
        local entry = list[index]
        if entry then
            item.text:SetFont(look.font, s * edit.FOOT_FONT, "")
            item.text:SetText(entry.word)
            item.text:Show()
            item.width = setGlyph(item.glyph, entry.key, glyph) + space + item.text:GetStringWidth()
            total = total + item.width + (index > 1 and s * 0.4 or 0)
        else
            item.glyph.icon:Hide()
            item.glyph.text:Hide()
            item.glyph.cap:Hide()
            item.text:Hide()
        end
    end
    local pad = s * 0.3
    local footH = s * 0.5
    local cy = height - footH * 0.5 - s * 0.2
    window.foot:SetShown(#list > 0)
    if look.modern then
        placeBox(window.foot, window, pad, cy - s * 0.36, width - pad * 2, 1)
    else
        placeBox(window.foot, window, (width - total) / 2 - pad, cy - footH / 2, total + pad * 2, footH)
    end
    local x = (width - total) / 2
    for index, item in ipairs(window.items) do
        if list[index] then
            placeGlyph(item.glyph, window, x, cy)
            item.text:ClearAllPoints()
            item.text:SetPoint("LEFT", window, "TOPLEFT", x + item.glyph.width + space, -cy)
            x = x + item.width + s * 0.4
        end
    end
end

local function layoutDialog(window, s, width)
    local dialog = edit.dialogFrame
    dialog:SetShown(edit.dialog ~= nil)
    if not edit.dialog then
        return
    end
    local w = look.modern and width or s * edit.DIALOG_W
    local h = s * (look.modern and edit.WINDOW_H or edit.DIALOG_H)
    dialog:SetSize(w, h)
    dialog:ClearAllPoints()
    dialog:SetPoint("TOP", window, "TOPLEFT", width / 2, look.modern and 0 or -s * 0.8)
    dialog.text:SetFont(look.font, s * edit.NAME_FONT, "")
    dialog.text:SetText(edit.dialog.replace and "Replace the action in this slot?" or "Remove this action from the hotbar?")
    dialog.text:ClearAllPoints()
    dialog.text:SetPoint("CENTER", dialog, "TOP", 0, -s * (look.modern and 0.69 or 0.48))
    dialog.hint:SetFont(look.font, s * edit.FOOT_FONT, "")
    dialog.hint:SetText(held() and "Release the triggers to choose." or
        ("Left/Right   " .. xiv.Pad.keyName("PAD1") .. " Confirm   " .. xiv.Pad.keyName("PAD2") .. " Cancel"))
    local measured, available = dialog.hint:GetStringWidth(), w - s * 0.45
    if measured > available then
        dialog.hint:SetFont(look.font, s * edit.FOOT_FONT * available / measured, "")
    end
    dialog.hint:ClearAllPoints()
    dialog.hint:SetPoint("CENTER", dialog, "TOP", 0, -s * (look.modern and 2.64 or 2.1))
    local bw, bh = s * edit.BUTTON_W, s * edit.BUTTON_H
    if look.framed then bh = s * 0.91 end
    for index, choice in ipairs(dialog.buttons) do
        local cx = w / 2 + (index == 1 and -1 or 1) * (bw / 2 + s * 0.25)
        local cy = s * (look.modern and 1.65 or 1.28)
        placeBox(look.modern and choice.surface or choice.art, dialog, cx - bw / 2, cy - bh / 2, bw, bh)
        choice.text:SetFont(look.font, s * edit.FOOT_FONT * 1.1, "")
        choice.text:ClearAllPoints()
        choice.text:SetPoint("CENTER", dialog, "TOPLEFT", cx, -cy)
        local on = index == edit.dialog.choice
        if look.modern then
            if choice.highlighted ~= on then
                xiv.Theme.panel(choice.surface, on)
                choice.highlighted = on
            end
            choice.text:SetShadowColor(0, 0, 0, 0.9)
            if on then choice.text:SetTextColor(xiv.Theme.accent()) else choice.text:SetTextColor(0.9, 0.9, 0.9) end
        elseif on then
            choice.art:SetColorTexture(0.78, 0.89, 1, 1)
            choice.text:SetTextColor(0.02, 0.06, 0.12)
            choice.text:SetShadowColor(0, 0, 0, 0)
        else
            choice.art:SetColorTexture(0.12, 0.18, 0.26, 1)
            choice.text:SetTextColor(1, 1, 1)
        end
    end
end

local function textWidths(window)
    return window.name:GetStringWidth() + window.items[1].text:GetStringWidth() + window.items[2].text:GetStringWidth()
end

local function styleIcon(window, size, visible)
    local flat = look.modern
    local key = visible and look.key or "ellesmere"
    if flat and not window.flatIcon then window.icon:RemoveMaskTexture(window.iconMask) end
    -- Release the native mask before restoring the Starlight one. Hidden previews
    -- have no ring, including while a replacement prompt covers the icon.
    if view.draw.stockRing and (window.ringKey ~= key or window.ringSize ~= size) then
        view.draw.stockRing(window, key, size)
        window.ringKey, window.ringSize = key, size
    end
    if not flat and window.flatIcon then window.icon:AddMaskTexture(window.iconMask) end
    window.flatIcon = flat
    local crop = flat and (key == "ellesmere" and 0.08 or 0) or 0.06
    window.icon:SetTexCoord(crop, 1-crop, crop, 1-crop)
    window.icon:SetShown(visible)
    window.iconEdge:SetShown(visible and flat and not window.skin.native)
    window.gloss:SetShown(visible and not flat)
end

local function layoutWindow()
    local g = view.geo
    local s = g.size
    local window = edit.window
    local width, height = s * edit.WINDOW_W, s * edit.WINDOW_H
    window:SetSize(width, height)
    window:ClearAllPoints()
    window:SetPoint("BOTTOM", view.root, "TOPLEFT", g.middle, s * edit.WINDOW_RISE)
    local flat = look.modern
    local content = not (flat and edit.dialog)
    window.surface:SetShown(flat and content)
    if not flat then layoutBand(window.band, window, width, height, s * edit.FADE) end
    window.title:SetShown(content)
    window.prompt:SetShown(content)
    window.title:SetFont(look.font, s * edit.TITLE_FONT, "")
    local titleIcon = flat and xiv.iconTag(math.floor(s * edit.TITLE_FONT * 1.36 + 0.5)) .. "  " or ""
    window.title:SetText(titleIcon .. "Edit Hotbar")
    window.title:ClearAllPoints()
    window.title:SetPoint("CENTER", window, "TOPLEFT", width / 2, -s * 0.45)
    window.prompt:SetFont(look.font, s * edit.PROMPT_FONT, "")
    window.prompt:SetText(edit.outside and edit.STAGE_PLACE or edit.source and edit.STAGE_TWO or edit.STAGE_ONE)
    window.prompt:ClearAllPoints()
    local picked = edit.source or edit.outside
    local promptY = flat and not picked and 1.5 or 1.15
    window.prompt:SetPoint("CENTER", window, "TOPLEFT", width / 2, -s * promptY)
    local texture, name = nil, nil
    if edit.outside then
        texture, name = edit.outside.texture, edit.outside.name
    elseif edit.source then
        texture, name = view.draw.texture(edit.source), view.draw.actionName(edit.source)
    end
    window.icon:SetTexture(texture)
    local size = s * edit.ICON
    styleIcon(window, size, content and picked ~= nil)
    window.name:SetShown(content and picked ~= nil)
    if content and picked then
        if window.nameLimited then
            window.name:SetWidth(0)
            window.name:SetWordWrap(true)
            window.nameLimited = nil
        end
        window.name:SetFont(look.font, s * edit.NAME_FONT, "")
        window.name:SetText(name or "")
        local nameWidth = window.name:GetStringWidth()
        local limit = width - size - s * 1.15
        if flat and nameWidth > limit then
            -- Let WoW truncate the rendered line without splitting UTF-8.
            window.name:SetWordWrap(false)
            window.name:SetWidth(limit)
            window.nameLimited = true
            nameWidth = limit
        end
        local total = size + s * 0.15 + nameWidth
        local left = (width - total) / 2
        window.icon:SetSize(size, size)
        window.icon:ClearAllPoints()
        window.icon:SetPoint("LEFT", window, "TOPLEFT", left, -s * 2.05)
        local fit = view.FRAME.fit
        window.gloss:SetSize(size * fit.scale, size * fit.scale)
        window.gloss:ClearAllPoints()
        window.gloss:SetPoint("TOPLEFT", window.icon, "TOPLEFT", size * fit.x, size * fit.y)
        window.name:ClearAllPoints()
        window.name:SetPoint("LEFT", window, "TOPLEFT", left + size + s * 0.15, -s * 2.05)
    end
    layoutFoot(window, s, width, height)
    layoutDialog(window, s, width)
    window.widths = textWidths(window)
end

local function settle(window)
    if textWidths(window) ~= window.widths then
        layoutWindow()
    end
end

local function layoutPrompt(shown)
    local prompt = edit.prompt
    prompt:SetShown(shown)
    if not shown then
        return
    end
    local g = view.geo
    local s = g.size
    local w, h = s * edit.EDIT_W, s * edit.EDIT_H
    prompt:SetSize(w, h)
    prompt:ClearAllPoints()
    prompt:SetPoint("CENTER", view.main, "TOPLEFT", g.middle, -(g.mainTop + s * edit.EDIT_Y))
    local margin = s * edit.BOX_MARGIN
    placeBox(prompt.box, prompt, -margin, -margin, w + 2 * margin, h + 2 * margin)
    local glyph = setGlyph(prompt.glyph, xiv.Pad.EDIT_KEY, s * edit.EDIT_GLYPH, w - s * 0.13)
    placeGlyph(prompt.glyph, prompt, (w - glyph) / 2, h * 0.3)
    prompt.text:SetFont(look.font, s * edit.EDIT_FONT, "")
    prompt.text:SetText(edit.active and "Exit" or "Edit")
    prompt.text:ClearAllPoints()
    prompt.text:SetPoint("CENTER", prompt, "TOPLEFT", w / 2, -h * 0.68)
end

local function setStrata(strata)
    if edit.strata == strata then
        return
    end
    edit.strata = strata
    view.root:SetFrameStrata(strata)
    view.tops.L:SetFrameStrata(strata)
    view.tops.R:SetFrameStrata(strata)
end

function edit.refresh()
    if not view.root then
        return
    end
    if edit.active and (not crossbar.enabled or not view.root:IsShown()) then
        edit.stop()
        return
    end
    build()
    style()
    setStrata(edit.active and "DIALOG" or "MEDIUM")
    edit.overlay:SetShown(edit.active)
    edit.window:SetShown(edit.active)
    edit.window:SetScript("OnUpdate", edit.active and settle or nil)
    if edit.active then
        layoutWindow()
    end
    layoutPrompt(crossbar.enabled and xiv.setting("xhbEdit") and xiv.Pad.EDIT_KEY ~= ""
        and not xiv.setting("xhbLock") and not InCombatLockdown() and held())
end

function edit.restyle()
    look.key = nil
    if edit.window then edit.window.ringKey = nil end
    edit.refresh()
end

crossbar.onChange(edit.refresh)
xiv.Binds.onCommit(bookEditBinding)

xiv.on("PLAYER_REGEN_DISABLED", function()
    edit.stop()
    if edit.prompt then edit.prompt:Hide() end
end)

xiv.on("PLAYER_REGEN_ENABLED", function()
    if edit.pendingStop and crossbar.header then
        edit.pendingStop = nil
        crossbar.header:SetAttribute("xiv-editing", nil)
        if crossbar.enabled then apply() end
    end
    edit.refresh()
end)

xiv.onLoad(function()
    local frame = rawget(_G, "GamepadActionBarEditFrame")
    if type(frame) == "table" and type(frame.EnterBindingMode) == "function" and type(frame.ExitBindingMode) == "function" then
        hooksecurefunc(frame, "EnterBindingMode", edit.takeGameBind)
        hooksecurefunc(frame, "ExitBindingMode", edit.gameBindEnded)
    end
end)
