local _, xiv = ...

local nav = {}
xiv.PartyNav = nav

nav.STEPS = {
    { name = "AstraPadNavUp", dir = "up", key = "NAV_UP" },
    { name = "AstraPadNavDown", dir = "down", key = "NAV_DOWN" },
    { name = "AstraPadNavLeft", dir = "left", key = "NAV_LEFT" },
    { name = "AstraPadNavRight", dir = "right", key = "NAV_RIGHT" },
}

-- Clear only the temporary face buttons when the soft pick ends.
local BIND_PICK = [[
    self:ClearBindings()
    local pick = self:GetAttribute("xiv-pick")
    if not pick then return end
    local cancel = self:GetAttribute("xiv-cancel")
    local confirm = self:GetAttribute("xiv-confirm")
    if self:GetAttribute("state-astrafight") == "fight" then
        cancel = self:GetAttribute("xiv-combat-cancel")
        confirm = self:GetAttribute("xiv-combat-confirm")
    end
    if cancel then
        self:SetBindingClick(true, cancel, "AstraPadNavCancel")
    end
    local state = self:GetAttribute("state-astraroster")
    if confirm and state and state ~= "sample" and state ~= "solo" and state ~= "raid" then
        local unit = self:GetAttribute("xiv-u-" .. pick)
        if unit and UnitExists(unit) then
            self:SetBindingClick(true, confirm, "AstraPadNavConfirm")
        end
    end
]]

-- Reserve bare Up and Down even when there is no party. STEP absorbs the
-- press in that case so the hidden gamepad bar cannot use food or a spell.
local BIND_STEPS = [[
    local arrows = self:GetFrameRef("arrows")
    arrows:ClearBindings()
    if not self:GetAttribute("xiv-enabled") then
        return
    end
    local state = self:GetAttribute("state-astraroster")
    local prefix = self:GetAttribute("xiv-lb-prefix")
    for i = 1, 4 do
        local key = self:GetAttribute("xiv-key-" .. i)
        if self:GetAttribute("state-astrafight") == "fight" then
            key = self:GetAttribute("xiv-combat-key-" .. i)
        end
        if key then
            local click = self:GetAttribute("xiv-click-" .. i)
            arrows:SetBindingClick(true, key, click)
            if prefix and state and state ~= "sample" and state ~= "solo" and state ~= "raid" then
                arrows:SetBindingClick(true, prefix .. "-" .. key, click)
            end
        end
    end
]]

-- Occupancy changes can be handled in the secure environment during combat.
-- Stable-size replacements are checked by GUID once lockdown permits it.
local ROSTER = [[
    self:SetAttribute("xiv-pick", nil)
    self:SetAttribute("xiv-hard", nil)
    self:SetAttribute("xiv-previous", nil)
    self:ClearBindings()
    self:RunAttribute("xiv-bind-steps")
    local bar = self:GetFrameRef("crossbar")
    if bar and (bar:GetAttribute("xiv-mode") ~= "none" or bar:GetAttribute("ap-wheel")) then
        bar:RunAttribute("xiv-apply")
    end
]]

-- If a fight starts during an edit, release even the temporary Escape
-- and confirm bindings. Reassert the held bar last so LT/RT+B still casts.
local FIGHT = [[
    if newstate ~= "fight" then return end
    local editor = self:GetFrameRef("editor")
    if editor then editor:ClearBindings() end
    self:RunAttribute("xiv-bind-steps")
    self:RunAttribute("xiv-bind-pick")
    local bar = self:GetFrameRef("crossbar")
    if bar and (bar:GetAttribute("xiv-mode") ~= "none" or bar:GetAttribute("ap-wheel")) then
        bar:RunAttribute("xiv-apply")
    end
]]

-- Read LB on the direction click so WoW still owns the shoulder itself.
-- UnitIsUnit isn't available in restricted snippets. During combat the
-- cursor follows the last party unit this handler actually targeted.
local STEP = [[
    local h = owner
    self:SetAttribute("type", nil)
    self:SetAttribute("unit", nil)
    self:SetAttribute("macrotext", nil)
    local dir = self:GetAttribute("xiv-dir")
    local bar = h:GetFrameRef("crossbar")
    local pad = bar and GetGamePadState()
    local lb = pad and pad.buttons and pad.buttons[bar:GetAttribute("xiv-l1-index") or 0]
    local hard = lb or dir == "confirm"
    if not hard and (dir == "left" or dir == "right") then
        if h:GetAttribute("xiv-hard") then
            h:SetAttribute("xiv-previous", h:GetAttribute("xiv-hard"))
            h:SetAttribute("xiv-hard", nil)
        end
        self:SetAttribute("type", "macro")
        self:SetAttribute("macrotext", h:GetAttribute(dir == "right" and "xiv-target-next" or "xiv-target-prev"))
        return
    end

    local state = h:GetAttribute("state-astraroster")
    if not state or state == "solo" or state == "raid" or (hard and state == "sample") then
        return false
    end
    local pick = h:GetAttribute("xiv-pick")
    local current = h:GetAttribute("xiv-hard")
    if hard and current and SecureCmdOptionParse("[@target,help] 1; 0") ~= "1" then
        current = nil
    end
    if dir == "up" or dir == "down" then
        local cur = pick
        if hard then cur = current end
        local pos = cur and h:GetAttribute("xiv-position-" .. cur)
        local step = dir == "down" and 1 or -1
        if h:GetAttribute("xiv-reverse") then step = -step end
        local n = h:GetAttribute("xiv-n")
        pick = nil
        for s = 1, n do
            local nextPos = pos and (pos - 1 + step * s) % n + 1 or s
            if hard and not pos and step < 0 then nextPos = n + 1 - s end
            local e = h:GetAttribute("xiv-order-" .. nextPos)
            local unit = h:GetAttribute("xiv-u-" .. e)
            if h:GetAttribute("xiv-s-" .. e) or (unit and UnitExists(unit)) then
                pick = e
                break
            end
        end
    elseif dir == "confirm" and lb and pick then
        -- Bare A is temporarily ours, but LB+A must still target self.
        pick = 1
    end
    if not hard then
        h:SetAttribute("xiv-pick", pick)
        h:RunAttribute("xiv-bind-pick")
        -- Four-button double taps leave the D-pad free for a new pick.
        -- Keep the held bar's face actions above temporary A and B.
        if bar and (bar:GetAttribute("xiv-mode") ~= "none" or bar:GetAttribute("ap-wheel")) then
            bar:RunAttribute("xiv-apply")
        end
        return false
    end
    if dir == "left" then
        -- Only WoW knows the previous target, which can be a hostile unit.
        h:SetAttribute("xiv-hard", h:GetAttribute("xiv-previous"))
        h:SetAttribute("xiv-previous", current)
        self:SetAttribute("type", "macro")
        self:SetAttribute("macrotext", "/targetlasttarget")
    else
        local unit = pick and h:GetAttribute("xiv-u-" .. pick)
        if not unit or not UnitExists(unit) then
            h:SetAttribute("xiv-pick", nil)
            h:ClearBindings()
            return false
        end
        if current ~= pick then h:SetAttribute("xiv-previous", current) end
        h:SetAttribute("xiv-hard", pick)
        self:SetAttribute("type", "target")
        self:SetAttribute("unit", unit)
    end
    h:SetAttribute("xiv-pick", nil)
    h:ClearBindings()
]]

local CANCEL = [[
    owner:SetAttribute("xiv-pick", nil)
    owner:ClearBindings()
    return false
]]

-- A controller trigger can also be WoW's self/focus modifier. Give the
-- deliberately chosen unit precedence only for this direct helpful click.
local PRESS = [[
    self:SetAttribute("unit", nil)
    self:SetAttribute("checkselfcast", true)
    self:SetAttribute("checkfocuscast", true)
    self:SetAttribute("checkmouseovercast", true)
    local h = owner
    local pick = h:GetAttribute("xiv-pick")
    if not pick or not down then
        return
    end
    local state = h:GetAttribute("state-astraroster")
    if state == "sample" or state == "solo" or state == "raid" then
        return
    end
    local unit = h:GetAttribute("xiv-u-" .. pick)
    if not unit or not UnitExists(unit) then
        h:SetAttribute("xiv-pick", nil)
        h:ClearBindings()
        return
    end
    local action = self:GetAttribute("action")
    if not action then
        return
    end
    local kind, id = GetActionInfo(action)
    local helpful = (kind == "spell" and IsSpellHelpful(id)) or (kind == "item" and IsHelpfulItem(id))
    if not helpful then
        return
    end
    self:SetAttribute("checkselfcast", false)
    self:SetAttribute("checkfocuscast", false)
    self:SetAttribute("checkmouseovercast", false)
    self:SetAttribute("unit", unit)
    if h:GetAttribute("xiv-keep") ~= 1 then
        return nil, "used"
    end
]]

local PRESS_AFTER = [[
    self:SetAttribute("unit", nil)
    self:SetAttribute("checkselfcast", true)
    self:SetAttribute("checkfocuscast", true)
    self:SetAttribute("checkmouseovercast", true)
    owner:SetAttribute("xiv-pick", nil)
    owner:ClearBindings()
]]

local function onAttribute(header, name, value)
    if name == "xiv-pick" then
        xiv.Log.add("nav-pick", value and (header:GetAttribute("xiv-u-" .. value) or "sample") or "dropped")
        xiv.Party.update()
        if xiv.CrossbarView and xiv.CrossbarView.updateTints then xiv.CrossbarView.updateTints() end
    end
end

local function makeButton(name, snippet)
    local button = CreateFrame("Button", name, nav.header, "SecureActionButtonTemplate")
    button:RegisterForClicks("AnyDown")
    button:SetAttribute("useOnKeyDown", true)
    SecureHandlerWrapScript(button, "OnClick", nav.header, snippet)
    return button
end

local function build()
    if nav.built then return end
    local header = CreateFrame("Frame", "AstraPadPartyNav", UIParent, "SecureHandlerStateTemplate")
    nav.header = header
    nav.arrows = CreateFrame("Frame", "AstraPadDirections", UIParent, "SecureHandlerBaseTemplate")
    header:SetFrameRef("arrows", nav.arrows)
    header:SetAttribute("xiv-bind-pick", BIND_PICK)
    header:SetAttribute("xiv-bind-steps", BIND_STEPS)
    header:SetAttribute("_onstate-astraroster", ROSTER)
    header:SetAttribute("_onstate-astrafight", FIGHT)
    if xiv.Binds.editOwner then header:SetFrameRef("editor", xiv.Binds.editOwner) end
    for i, step in ipairs(nav.STEPS) do
        local button = makeButton(step.name, STEP)
        button:SetAttribute("xiv-dir", step.dir)
        header:SetAttribute("xiv-click-" .. i, step.name)
    end
    makeButton("AstraPadNavCancel", CANCEL)
    makeButton("AstraPadNavConfirm", STEP):SetAttribute("xiv-dir", "confirm")
    header:HookScript("OnAttributeChanged", onAttribute)
    nav.built = true
end

function nav.wrapPresses()
    local crossbar = xiv.Crossbar
    if nav.wrapped or not crossbar.built then return end
    nav.header:SetFrameRef("crossbar", crossbar.header)
    for index = 1, crossbar.SLOTS do
        SecureHandlerWrapScript(_G["AstraPadPress" .. index], "OnClick", nav.header, PRESS, PRESS_AFTER)
    end
    nav.wrapped = true
end

-- Preserve the selection while menus are open. Give their gamepad bindings
-- priority, including B, then restore both sets of overrides on close.
local function syncKeys(game)
    if not nav.built or InCombatLockdown() then return end
    local header = nav.header
    local editing = (xiv.CrossbarEdit and xiv.CrossbarEdit.active) or (xiv.Options and xiv.Options.open)
    local function available(key)
        if not editing and key and key ~= "" and not game[xiv.Pad.baseKey(key)] then return key end
        return nil
    end
    for i, step in ipairs(nav.STEPS) do
        local key = xiv.Pad[step.key]
        header:SetAttribute("xiv-key-" .. i, available(key))
        header:SetAttribute("xiv-combat-key-" .. i, key ~= "" and key or nil)
    end
    local confirm = xiv.setting("navConfirm") and "PAD1" or nil
    header:SetAttribute("xiv-lb-prefix", xiv.Pad.modifierOf(xiv.Keybinds.LAYER_MOD))
    header:SetAttribute("xiv-confirm", available(confirm))
    header:SetAttribute("xiv-combat-confirm", confirm)
    header:SetAttribute("xiv-cancel", available(xiv.Pad.NAV_CANCEL))
    header:SetAttribute("xiv-combat-cancel", xiv.Pad.NAV_CANCEL ~= "" and xiv.Pad.NAV_CANCEL or nil)
    SecureHandlerExecute(header, [[
        self:RunAttribute("xiv-bind-steps")
        self:RunAttribute("xiv-bind-pick")
        local bar = self:GetFrameRef("crossbar")
        if bar and (bar:GetAttribute("xiv-mode") ~= "none" or bar:GetAttribute("ap-wheel")) then
            bar:RunAttribute("xiv-apply")
        end
    ]])
end

function nav.updateConfirm()
    syncKeys(xiv.Binds.gameKeys())
end

local GROUP = "[@raid1,exists] raid; [@party4,exists] four; [@party3,exists] three; [@party2,exists] two; [@party1,exists] one; solo"
local SAMPLE = "[combat][@raid1,exists][@party1,exists][group] solo; sample"

local function roster()
    if IsInRaid() then return "raid" end
    local ids = {}
    for i, unit in ipairs(xiv.PartyList.UNITS) do
        ids[i] = xiv.ask(UnitGUID, unit) or (UnitExists(unit) and unit or "-")
    end
    return table.concat(ids, ":")
end

-- A pick always identifies the original unit button. Sorting only changes
-- the order we visit them, so an active heal cannot move to another player.
function nav.syncOrder()
    if not nav.built or InCombatLockdown() then return end
    local header, list = nav.header, xiv.PartyList
    for position = 1, #list.UNITS do
        local index = list.order and list.order[position] or position
        if header:GetAttribute("xiv-order-" .. position) ~= index then
            header:SetAttribute("xiv-order-" .. position, index)
            header:SetAttribute("xiv-position-" .. index, position)
        end
    end
end

-- Follow mouse clicks and native targeting while the secure header is
-- writable. Never pass a secret unit comparison into the secure state.
local function syncTarget()
    if not nav.built or InCombatLockdown() then return end
    local header = nav.header
    local index
    if header:GetAttribute("xiv-enabled") and not xiv.Party.samples and not IsInRaid() and IsInGroup() then
        for i, unit in ipairs(xiv.PartyList.UNITS) do
            if xiv.ask(UnitIsUnit, unit, "target") == true then
                index = i
                break
            end
        end
    end
    local current = header:GetAttribute("xiv-hard")
    if index ~= current then
        header:SetAttribute("xiv-previous", current)
        header:SetAttribute("xiv-hard", index)
    end
end

function nav.refresh()
    if InCombatLockdown() then
        nav.pending = true
        return false
    end
    nav.pending = false
    build()
    nav.wrapPresses()
    local header = nav.header
    local samples = xiv.Party.samples
    nav.crossbarOn = xiv.Crossbar.enabled
    nav.roster = roster()
    header:SetAttribute("xiv-pick", nil)
    header:SetAttribute("xiv-enabled", xiv.setting("nav") and nav.crossbarOn and (samples or xiv.PartyList.shows()) and true or nil)
    header:SetAttribute("xiv-keep", xiv.setting("navKeep") and 1 or 0)
    header:SetAttribute("xiv-reverse", xiv.setting("partyGrow") == "up" and true or nil)
    header:SetAttribute("xiv-target-next", xiv.Keybinds.cycle("/targetenemy"))
    header:SetAttribute("xiv-target-prev", xiv.Keybinds.cycle("/targetenemy 1"))
    header:SetAttribute("xiv-n", #xiv.PartyList.UNITS)
    nav.syncOrder()
    for i, unit in ipairs(xiv.PartyList.UNITS) do
        local sample = samples and samples[i].sample
        header:SetAttribute("xiv-s-" .. i, sample)
        header:SetAttribute("xiv-u-" .. i, not sample and unit or nil)
    end
    if not nav.driver then RegisterStateDriver(header, "astrafight", "[combat] fight; idle") end
    local driver = samples and SAMPLE or GROUP
    if nav.driver ~= driver then
        RegisterStateDriver(header, "astraroster", driver)
        nav.driver = driver
    end
    syncTarget()
    syncKeys(xiv.Binds.gameKeys())
    return true
end

function nav.pick()
    local index = nav.built and nav.header:GetAttribute("xiv-pick")
    if index then return nav.header:GetAttribute("xiv-u-" .. index) end
end

-- Mirror the secure press's roster checks for the display only. In particular
-- the preview's player row must never redirect a range query.
function nav.rangeUnit()
    local unit = nav.pick()
    if not unit then return end
    local state = nav.header:GetAttribute("state-astraroster")
    if not state or state == "sample" or state == "solo" or state == "raid" then return end
    if xiv.ask(UnitExists, unit) then return unit end
end

function nav.pickSample()
    local index = nav.built and nav.header:GetAttribute("xiv-pick")
    if index then return nav.header:GetAttribute("xiv-s-" .. index) end
end

local function assignment(key)
    local action = GetBindingAction(key, true)
    return action and action ~= "" and action or "unbound"
end

local orderNames = {group="Group order", roles="Tank first", self="Me first"}

function nav.describe()
    if not nav.built or not nav.header:GetAttribute("xiv-enabled") then
        return { "Party navigation off." }
    end
    local state = nav.header:GetAttribute("state-astraroster")
    local mode = "party"
    if state == "sample" then
        mode = "preview"
    elseif not state or state == "solo" or state == "raid" then
        mode = (state or "waiting") .. " (up/down do nothing)"
    end
    return {
        "Party navigation " .. mode .. ", selection " .. tostring(nav.pick() or nav.pickSample() or "none"),
        "Party frames  " .. (orderNames[xiv.setting("partyOrder")] or orderNames.group)
            .. "  |  " .. xiv.setting("partyWidth") .. " x " .. xiv.setting("partyHeight")
            .. "  |  Scale " .. xiv.setting("partyScale") .. "%",
        "Up " .. assignment(xiv.Pad.NAV_UP) .. ", Down " .. assignment(xiv.Pad.NAV_DOWN),
    }
end

local function checkRoster()
    if not nav.built or InCombatLockdown() then return end
    local current = roster()
    if nav.roster ~= current then
        nav.roster = current
        nav.header:SetAttribute("xiv-pick", nil)
        nav.header:SetAttribute("xiv-hard", nil)
        nav.header:SetAttribute("xiv-previous", nil)
        ClearOverrideBindings(nav.header)
    end
    syncTarget()
end

xiv.Crossbar.onChange(function()
    if xiv.Crossbar.enabled ~= nav.crossbarOn or (xiv.Crossbar.built and not nav.wrapped) then
        nav.refresh()
    end
end)
xiv.Binds.onCommit(syncKeys)
xiv.on("PLAYER_LOGIN", nav.refresh)
xiv.on("PLAYER_TARGET_CHANGED", syncTarget)
xiv.on("GROUP_ROSTER_UPDATE", checkRoster)
xiv.on("PLAYER_ENTERING_WORLD", checkRoster)
xiv.on("PLAYER_REGEN_ENABLED", function()
    if nav.pending then nav.refresh() else checkRoster() end
end)
