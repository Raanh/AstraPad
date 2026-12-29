local _, xiv = ...

local crossbar = {}
xiv.Crossbar = crossbar

crossbar.SETS = 8
crossbar.SLOTS = 8
crossbar.SIDES = { "L", "R" }
crossbar.PICK = { 5, 8, 6, 7, 1, 4, 2, 3 }
crossbar.HOLD_TICKS = 3
crossbar.WATCH_EVERY = 0.25
crossbar.UNSTICK = [[self:RunAttribute("xiv-sync", "watch")]]
crossbar.STUCK_AFTER = 0.5
crossbar.watchClock = 0
crossbar.stuckSince = nil
crossbar.stuckLogged = false
crossbar.lostText = ""
crossbar.ATTACK = 6603
crossbar.SHOOT = 5019
crossbar.AUTO_SHOT = 75
crossbar.START_ATTACK = "/startattack [@target,harm,nodead]"
crossbar.CAST_CLICK = "\n/click AstraPadCast LeftButton 1\n/click AstraPadCast LeftButton 0"
crossbar.CALM = {
    652, 2070, 6770, 6771, 11297, 11298,
    1776, 1777, 1780, 1781, 8629, 8630, 11285, 11286, 11287, 11288, 12540, 13579, 24698, 28456,
    2094, 6505, 21060,
    118, 1168, 1192, 1219, 12824, 12825, 12826, 12827, 12828, 12829, 13323, 14621, 15534, 27760, 28271, 28272,
    29124, 29848, 477, 28285, 28286, 28270,
    2637, 5299, 18657, 18658, 18659, 18660,
    1425, 9484, 9485, 9486, 10955, 10956, 11444,
    19386, 20940, 20941, 24131, 24132, 24133, 24134, 24135, 24335, 24336, 26180, 26233, 26748,
    1988, 19503, 23601,
    654, 663, 1045, 1397, 5782, 5783, 6213, 6214, 6215, 6216, 12096, 12542, 22678, 26070, 26580, 27641, 27990,
    29168, 30002,
    453, 8126, 8192, 8193, 10953, 10954,
    2908, 2910, 8955, 8956, 9901, 9902,
    710, 7664, 8994, 18647, 18648, 24466, 27565,
    6358, 6359, 20407,
    605, 627, 1293, 10911, 10912, 10913, 10914, 11446, 15690,
    20066,
}
crossbar.TAP_DEFAULT = "/targetenemy"
crossbar.TAP_MACROS = {
    TARGETNEARESTENEMY = "/targetenemy",
    TARGETPREVIOUSENEMY = "/targetenemy 1",
    TARGETNEARESTENEMYPLAYER = "/targetenemyplayer",
    TARGETPREVIOUSENEMYPLAYER = "/targetenemyplayer 1",
    TARGETNEARESTFRIEND = "/targetfriend",
    TARGETPREVIOUSFRIEND = "/targetfriend 1",
    TARGETNEARESTFRIENDPLAYER = "/targetfriendplayer",
    TARGETPREVIOUSFRIENDPLAYER = "/targetfriendplayer 1",
    TARGETSELF = "/target player",
    TARGETLASTTARGET = "/targetlasttarget",
    TARGETLASTHOSTILE = "/targetlastenemy",
    ASSISTTARGET = "/assist",
}
-- Only existing set numbers go into a state driver. Zero means manual on
-- a bonus page, or inherit the page when used for the stealth override.
local function formSetting(key)
    local n = xiv.setting(key)
    if type(n) ~= "number" or n < 0 or n > crossbar.SETS or n % 1 ~= 0 then
        return xiv.DEFAULTS[key]
    end
    return n
end

local druidPage = { [768] = 1, [5487] = 3, [9634] = 3 }
function crossbar.formDriver()
    if xiv.setting("xhbForms") ~= true then return "0" end
    local class = UnitClass and select(2, UnitClass("player"))
    local clauses, pages = {}, {}
    local stealth = formSetting("xhbStealthSet")
    -- The tens digit identifies the state. If two pages share a set, a
    -- transition still ends any manual R1 override made on the first page.
    if stealth > 0 then clauses[1] = "[stealth] " .. (50 + stealth) end
    for i = 1, 4 do
        pages[i] = i * 10 + formSetting("xhbForm" .. i)
        clauses[#clauses+1] = "[bonusbar:" .. i .. "] " .. pages[i]
    end
    if class == "DRUID" and GetShapeshiftFormInfo then
        -- Recasting a form can briefly leave the client without a bonus
        -- page. Learn the actual stance buttons instead of assuming order.
        local count = xiv.ask(GetNumShapeshiftForms)
        for i = 1, type(count) == "number" and count or 0 do
            local ok, _, _, _, spell = pcall(GetShapeshiftFormInfo, i)
            local page = ok and not xiv.isSecret(spell) and druidPage[spell]
            if page then clauses[#clauses+1] = "[form:" .. i .. "] " .. pages[page] end
        end
    elseif class == "ROGUE" and stealth == 0 then
        clauses[#clauses+1] = "[stealth] " .. pages[1]
    end
    clauses[#clauses+1] = "0"
    return table.concat(clauses, "; ")
end

local function updateFormDriver()
    if not crossbar.header then return end
    if InCombatLockdown() then
        crossbar.formsPending = true
        return
    end
    crossbar.formsPending = nil
    local driver = crossbar.formDriver()
    if driver ~= crossbar.registeredForms then
        RegisterStateDriver(crossbar.header, "xivform", driver)
        crossbar.registeredForms = driver
    end
end

function crossbar.formsSummary()
    local form = crossbar.header and tonumber(crossbar.header:GetAttribute("state-xivform"))
    local page = tonumber(xiv.ask(SecureCmdOptionParse, "[bonusbar:1] 1; [bonusbar:2] 2; [bonusbar:3] 3; [bonusbar:4] 4; 0"))
    local active = form and math.floor(form / 10) or 0
    local label = page and page > 0 and ("page " .. page) or "no bonus page"
    if active == 5 then label = "stealth override" elseif active > 0 then label = "page " .. active end
    return "Forms " .. (xiv.setting("xhbForms") and "on" or "off") .. "  /  " .. label
        .. "  /  active set " .. crossbar.baseSet() .. "  /  manual set " .. crossbar.state().set
end

crossbar.ROUTES = { wxl = "xhbWXL", wxr = "xhbWXR", lr = "xhbLRBar", rl = "xhbRLBar" }
crossbar.ROUTE_DEFAULTS = { wxl = "2L", wxr = "2R", lr = "X1", rl = "X2" }
crossbar.EXTRA = 2
crossbar.ROUTED = { "WXL", "WXR", "LR", "RL" }
crossbar.NATIVE_SETS = 3
crossbar.NATIVE_PAGE = 28
crossbar.NATIVE_SPAN = 124
crossbar.NATIVE_OFFSET = { L = 3, R = 11, B = 19 }
crossbar.NATIVE_ORDER = { 2, 1, 3, 4, 6, 5, 7, 8 }
crossbar.STEPS = { { name = "AstraPadSetNext", step = 1 }, { name = "AstraPadSetPrev", step = -1 } }
crossbar.KEYBOARD = { { 13, 72 }, { 145, 180 }, { 73, 120 } }
crossbar.WATCHED = {
    ["xiv-mode"] = true,
    ["xiv-set"] = true,
    ["xiv-formset"] = true,
    ["xiv-latch"] = true,
    ["xiv-window"] = true,
    ["xiv-press"] = true,
    ["xiv-layer-on"] = true,
}
crossbar.built = false
crossbar.guard = nil
crossbar.editorWatched = false
crossbar.enabled = false
crossbar.wanted = nil
crossbar.listeners = {}
crossbar.debug = false
crossbar.map = nil

local APPLY = [[
    local mode = self:GetAttribute("xiv-mode") or "none"
    self:ClearBindings()
    if self:GetAttribute("ap-wheel") then
        if mode == "PICK" or (not PlayerInCombat() and (self:GetAttribute("xiv-window") or self:GetAttribute("xiv-editing") == 1)) then
            self:RunAttribute("ap-close")
        else
            self:RunAttribute("ap-bind")
            return
        end
    end
    if mode == "none" then
        return
    end
    -- A state driver or a picker release can restore a held bar without
    -- another trigger-down. Always give that bar a secure release check.
    if mode ~= "PICK" and mode ~= self:GetAttribute("xiv-latch")
        and self:GetAttribute("state-xivtick") ~= "tick" then
        self:SetAttribute("state-xivtick", "tick")
    end
    if self:GetAttribute("xiv-window") == 1 and self:GetAttribute("xiv-editing") ~= 1 and not PlayerInCombat() then
        return
    end
    if mode == "PICK" and self:GetAttribute("xiv-layer") == 1 and self:GetAttribute("xiv-editing") ~= 1 then
        local pad = GetGamePadState()
        local held = pad and pad.buttons
        if self:GetAttribute("xiv-l1-ours") or not (held and held[self:GetAttribute("xiv-l1-index") or 0]) then
            for v = 1, self:GetAttribute("xiv-nmod") or 0 do
                self:SetBindingClick(true, self:GetAttribute("xiv-mod-key-" .. v), "AstraPadLayerKey")
            end
        end
    end
    if mode == "PICK" and self:GetAttribute("xiv-layer-on") == 1 then
        for n = 1, self:GetAttribute("xiv-nlayer") or 0 do
            local key = self:GetAttribute("xiv-layer-key-" .. n)
            local command = self:GetAttribute("xiv-layer-cmd-" .. n)
            if command then
                self:SetBinding(true, key, command)
            else
                self:SetBindingClick(true, key, self:GetAttribute("xiv-layer-click-" .. n))
            end
        end
        return
    end
    local nkeys = self:GetAttribute("xiv-nkeys") or 0
    local nvar = self:GetAttribute("xiv-nvar") or 0
    local target = "AstraPadPress"
    local slots
    if mode == "PICK" then
        target = "AstraPadPick"
    elseif mode == "L" or mode == "R" then
        local form = self:GetAttribute("xiv-formset") or 0
        local set = form > 0 and form or (self:GetAttribute("xiv-set") or 1)
        slots = "xiv-slot-" .. set .. mode .. "-"
    else
        local step = self:GetAttribute("xiv-ex-" .. mode .. "-cycle")
        if step then
            local form = self:GetAttribute("xiv-formset") or 0
            local set = form > 0 and form or (self:GetAttribute("xiv-set") or 1)
            set = (set - 1 + step) % 8 + 1
            slots = "xiv-slot-" .. set .. (self:GetAttribute("xiv-ex-" .. mode .. "-side") or "L") .. "-"
        else
            slots = "xiv-ex-" .. mode .. "-"
        end
    end
    local first = 1
    if (mode == "WXL" or mode == "WXR") and self:GetAttribute("xiv-wx8") ~= 1 then
        first = 5
    end
    if mode ~= "PICK" and self:GetAttribute("xiv-editing") == 1 and not PlayerInCombat() then
        target = "AstraPadEdit"
    end
    if mode ~= "PICK" and self:GetAttribute("xiv-edit") == 1 then
        for v = 1, self:GetAttribute("xiv-nedit") or 0 do
            local key = self:GetAttribute("xiv-edit-key-" .. v)
            if key then
                self:SetBindingClick(true, key, "AstraPadEditKey")
            end
        end
    end
    if mode ~= "PICK" and target ~= "AstraPadEdit" then
        for v = 1, self:GetAttribute("xiv-ntc") or 0 do
            local key = self:GetAttribute("xiv-tc-key-" .. v)
            local command = self:GetAttribute("xiv-tc-cmd-" .. v)
            if command then
                self:SetBinding(true, key, command)
            else
                self:SetBindingClick(true, key, self:GetAttribute("xiv-tc-click-" .. v))
            end
        end
    end
    if mode ~= "PICK" and self:GetAttribute("xiv-duty") == 1 then
        for v = 1, self:GetAttribute("xiv-nduty") or 0 do
            local key = self:GetAttribute("xiv-duty-key-" .. v)
            if key then
                self:SetBindingClick(true, key, "AstraPadDuty")
            end
        end
    end
    for i = first, nkeys do
        if slots then
            local press = self:GetFrameRef("xiv-press-" .. i)
            local action = self:GetAttribute(slots .. i)
            if press then
                press:SetAttribute("type", action and "action" or nil)
                press:SetAttribute("action", action)
            end
        end
        for v = 1, nvar do
            local key = self:GetAttribute("xiv-key-" .. i .. "-" .. v)
            if key then
                self:SetBindingClick(true, key, target .. i)
            end
        end
    end
]]

local SYNC = [[
    local reason = ...
    local cur = self:GetAttribute("xiv-mode") or "none"
    if cur == "PICK" then
        return
    end
    local ltIndex = self:GetAttribute("xiv-lt-index") or 0
    local rtIndex = self:GetAttribute("xiv-rt-index") or 0
    local pad = GetGamePadState()
    local held = pad and pad.buttons
    -- A missing sample during a click says nothing about a release.
    -- Keep the current slot and let the next secure tick check again.
    if reason == "press" and not held then return end
    local mods = self:GetAttribute("xiv-mods") or "none"
    local lt, rt = held and held[ltIndex], held and held[rtIndex]
    local latch = self:GetAttribute("xiv-latch")
    -- Alt/Shift can lag behind both trigger-up events. Never add a
    -- released trigger back to a known physical sample.
    if not held or ltIndex == 0 or rtIndex == 0 then
        if cur == "none" and not lt and not rt then return end
        lt = lt or mods == "L" or mods == "LR"
        rt = rt or mods == "R" or mods == "LR"
    end
    -- Allow one transient empty sample on a single held bar. Recheck
    -- even if the corresponding modifier-up event never arrives.
    if self:GetAttribute("xiv-release-wait") then
        self:SetAttribute("xiv-release-wait", nil)
    elseif reason == "tick" and not lt and not rt and mods ~= "none" and cur ~= latch
        and cur ~= "none" and cur ~= "LR" and cur ~= "RL" then
        self:SetAttribute("xiv-release-wait", 1)
        return true
    end
    local nextMode = cur
    if lt and rt and self:GetAttribute("xiv-lrbar") == 1 then
        if cur ~= "LR" and cur ~= "RL" then
            nextMode = self:GetAttribute("xiv-first") == "R" and "RL" or "LR"
        end
        self:SetAttribute("xiv-used-L", 1)
        self:SetAttribute("xiv-used-R", 1)
        self:SetAttribute("xiv-armed-L", nil)
        self:SetAttribute("xiv-armed-R", nil)
    elseif cur == "LR" or cur == "RL" then
        nextMode = latch or "none"
        if self:GetAttribute("xiv-activation") ~= "toggle" then
            nextMode = (lt and "L") or (rt and "R") or nextMode
        end
    elseif reason and ltIndex > 0 and rtIndex > 0 and not lt and not rt
        and cur ~= "none" and cur ~= latch then
        nextMode = latch or "none"
    end
    if nextMode ~= cur then
        self:SetAttribute("xiv-mode", nextMode)
        self:RunAttribute("xiv-apply")
    end
]]

local TICK = [[
    if newstate ~= "idle" then
        return
    end
    local pad = GetGamePadState()
    local held = pad and pad.buttons
    local again = false
    if self:GetAttribute("ap-wheel") then
        self:RunAttribute("ap-poll")
        again = self:GetAttribute("ap-wheel") and true or false
    end
    for _, side in ipairs(newtable("L", "R")) do
        local armed = self:GetAttribute("xiv-armed-" .. side) or 0
        if armed > 0 then
            armed = armed - 1
            if armed > 0 then
                self:SetAttribute("xiv-armed-" .. side, armed)
                again = true
            else
                self:SetAttribute("xiv-armed-" .. side, nil)
            end
        end
        local index = self:GetAttribute(side == "L" and "xiv-lt-index" or "xiv-rt-index") or 0
        if held and held[index] then
            self:SetAttribute("xiv-held-" .. side, (self:GetAttribute("xiv-held-" .. side) or 0) + 1)
            again = true
        end
    end
    local r1 = self:GetAttribute("xiv-r1-index") or 0
    if self:GetAttribute("xiv-mode") == "PICK" and r1 > 0 then
        if held and held[r1] then
            self:SetAttribute("xiv-r1-ticks", (self:GetAttribute("xiv-r1-ticks") or 0) + 1)
            local layer = self:GetAttribute("xiv-layer") == 1 and self:GetAttribute("xiv-editing") ~= 1
                and held[self:GetAttribute("xiv-l1-index") or 0] and 1 or nil
            if layer ~= self:GetAttribute("xiv-layer-on") then
                self:SetAttribute("xiv-layer-on", layer)
                if layer then
                    self:SetAttribute("xiv-picked", 1)
                end
                self:RunAttribute("xiv-apply")
            end
            again = true
        elseif self:GetAttribute("xiv-picked") or self:GetAttribute("xiv-r1-lost") then
            self:RunAttribute("xiv-unpick", held and held[self:GetAttribute("xiv-lt-index") or 0],
                held and held[self:GetAttribute("xiv-rt-index") or 0])
        else
            self:SetAttribute("xiv-r1-lost", 1)
            again = true
        end
    end
    if self:RunAttribute("xiv-sync", "tick") or again then
        self:SetAttribute("state-xivtick", "tick")
    end
]]

-- A swallowed trigger-up can precede the last modifier-up. The secure
-- driver is still allowed to restore ordinary bindings in combat.
local MODS = [[
    self:SetAttribute("xiv-mods", newstate)
    self:RunAttribute("xiv-sync", newstate == "none" and "release" or nil)
]]

local FORM = [[
    self:SetAttribute("xiv-formset", (tonumber(newstate) or 0) % 10)
    local mode = self:GetAttribute("xiv-mode")
    if mode and mode ~= "none" and mode ~= "PICK" then
        self:RunAttribute("xiv-sync", "form")
        if self:GetAttribute("xiv-mode") == mode then
            self:RunAttribute("xiv-apply")
        end
    end
]]

local FIGHT = [[
    if self:GetAttribute("ap-wheel") and (tonumber(newstate) == 1 or self:GetAttribute("ap-combat")) then
        self:RunAttribute("ap-close")
        self:RunAttribute("xiv-apply")
    end
    if (newstate == 1 or newstate == "1") and self:GetAttribute("xiv-editing") == 1 then
        self:SetAttribute("xiv-editing", nil)
        self:RunAttribute("xiv-apply")
    end
    if self:GetAttribute("xiv-autoswitch") ~= 1 then
        return
    end
    local list = tonumber(newstate) == 1 and "drawn" or "sheathed"
    if self:GetAttribute("xiv-" .. list .. "-custom") ~= 1 then
        return
    end
    local set = self:GetAttribute("xiv-cycle-" .. list .. "-1")
    if not set then
        return
    end
    self:SetAttribute("xiv-set", set)
    local mode = self:GetAttribute("xiv-mode")
    if mode and mode ~= "none" and mode ~= "PICK" then
        self:RunAttribute("xiv-apply")
    end
]]

local GUARD = [[
    if newstate == "next" then
        return
    end
    local count = self:GetAttribute("xiv-keys") or 0
    if newstate == "idle" then
        for n = 1, count do
            self:ClearBinding(self:GetAttribute("xiv-key-" .. n))
        end
        return
    end
    local editing = self:GetAttribute("xiv-editor")
    for n = 1, count do
        if not (editing and self:GetAttribute("xiv-trigger-" .. n)) then
            self:SetBindingClick(true, self:GetAttribute("xiv-key-" .. n), self:GetAttribute("xiv-click-" .. n))
        end
    end
    self:SetAttribute("state-xivguard", "next")
]]

local EDITOR_SHOW = [[
    owner:SetAttribute("xiv-editor", true)
    if owner:GetAttribute("state-xivguard") == "idle" then
        return
    end
    for n = 1, owner:GetAttribute("xiv-keys") or 0 do
        if owner:GetAttribute("xiv-trigger-" .. n) then
            owner:ClearBinding(owner:GetAttribute("xiv-key-" .. n))
        end
    end
]]

local EDITOR_HIDE = [[
    owner:SetAttribute("xiv-editor", false)
    if owner:GetAttribute("state-xivguard") == "idle" then
        return
    end
    for n = 1, owner:GetAttribute("xiv-keys") or 0 do
        if owner:GetAttribute("xiv-trigger-" .. n) then
            owner:SetBindingClick(true, owner:GetAttribute("xiv-key-" .. n), owner:GetAttribute("xiv-click-" .. n))
        end
    end
]]

local TRIGGER_CORE = [[
    local side, down = ...
    local other = side == "L" and "R" or "L"
    local h = self
    if down and h:GetAttribute("ap-wheel") then
        h:RunAttribute("ap-close")
        h:RunAttribute("xiv-apply")
    end
    h:SetAttribute("xiv-press", side .. (down and " down" or " up"))
    local pad = GetGamePadState()
    local held = pad and pad.buttons
    local lt = held and held[h:GetAttribute("xiv-lt-index") or 0] and true or false
    local rt = held and held[h:GetAttribute("xiv-rt-index") or 0] and true or false
    if side == "L" then
        lt = down and true or false
    else
        rt = down and true or false
    end
    local otherHeld = (side == "L" and rt) or (side == "R" and lt)
    local activation = h:GetAttribute("xiv-activation") or "hold"
    local wx = h:GetAttribute("xiv-wxhb") == 1
    local lr = h:GetAttribute("xiv-lrbar") == 1
    local cur = h:GetAttribute("xiv-mode") or "none"
    local latch = h:GetAttribute("xiv-latch")
    local nextMode = cur
    if down then
        h:SetAttribute("xiv-used-" .. side, nil)
        h:SetAttribute("xiv-held-" .. side, 0)
        h:SetAttribute("xiv-waslatched-" .. side, latch == side and 1 or nil)
        if not otherHeld then
            h:SetAttribute("xiv-first", side)
        end
        if otherHeld then
            if lr then
                nextMode = other .. side
                h:SetAttribute("xiv-used-L", 1)
                h:SetAttribute("xiv-used-R", 1)
                h:SetAttribute("xiv-armed-L", nil)
                h:SetAttribute("xiv-armed-R", nil)
            end
        elseif wx and (h:GetAttribute("xiv-armed-" .. side) or 0) > 0 then
            nextMode = "WX" .. side
            latch = nil
            h:SetAttribute("xiv-armed-" .. side, nil)
            h:SetAttribute("xiv-wxpress-" .. side, 1)
        elseif activation == "toggle" then
            if latch == side then
                latch = nil
                nextMode = "none"
            else
                latch = side
                nextMode = side
            end
        else
            if latch and latch ~= side then
                latch = nil
            end
            nextMode = side
        end
        h:SetAttribute("state-xivtick", "tick")
    else
        local used = h:GetAttribute("xiv-used-" .. side) == 1
            or (h:GetAttribute("xiv-held-" .. side) or 0) >= (h:GetAttribute("xiv-holdticks") or 3)
        if h:GetAttribute("xiv-first") == side then
            h:SetAttribute("xiv-first", otherHeld and other or nil)
        end
        local wxPress = h:GetAttribute("xiv-wxpress-" .. side) == 1
        h:SetAttribute("xiv-wxpress-" .. side, nil)
        local fallback = otherHeld and other or "none"
        if cur == "LR" or cur == "RL" then
            nextMode = activation == "toggle" and "none" or fallback
        elseif cur == "WX" .. side then
            nextMode = fallback
            latch = nil
        elseif activation == "toggle" then
            nextMode = cur
        elseif activation == "mixed" then
            if h:GetAttribute("xiv-waslatched-" .. side) == 1 then
                latch = nil
                nextMode = fallback
            elseif not used and not otherHeld then
                latch = side
                nextMode = side
            else
                nextMode = fallback
            end
        else
            nextMode = fallback
        end
        if wx and not used and not otherHeld and not wxPress then
            h:SetAttribute("xiv-armed-" .. side, h:GetAttribute("xiv-dtticks") or 2)
            h:SetAttribute("state-xivtick", "tick")
        end
        if nextMode == "none" and latch then
            nextMode = latch
        end
    end
    h:SetAttribute("xiv-latch", latch)
    if nextMode ~= cur then
        if cur == "PICK" then
            h:SetAttribute("xiv-layer-on", nil)
            h:SetAttribute("xiv-l1-ours", nil)
        end
        h:SetAttribute("xiv-mode", nextMode)
        h:RunAttribute("xiv-apply")
    end
]]

local TRIGGER = [[
    owner:RunAttribute("xiv-trigger", self:GetAttribute("xiv-side"), down)
]]

-- Trigger shortcuts bypass the normal spell press. Consume the tap on
-- down, even when both buttons are released before the first timer tick.
local CHORD = [[
    if down then
        owner:SetAttribute("xiv-used-L", 1)
        owner:SetAttribute("xiv-used-R", 1)
    end
]]

local SETKEY = [[
    local h = owner
    if down and h:GetAttribute("ap-wheel") then
        h:RunAttribute("ap-close")
        h:RunAttribute("xiv-apply")
    end
    if h:GetAttribute("xiv-setchange") ~= 1 then
        return
    end
    local cur = h:GetAttribute("xiv-mode") or "none"
    local pad = GetGamePadState()
    local held = pad and pad.buttons
    local lt = held and held[h:GetAttribute("xiv-lt-index") or 0]
    local rt = held and held[h:GetAttribute("xiv-rt-index") or 0]
    local editing = h:GetAttribute("xiv-editing") == 1 and not PlayerInCombat()
    if h:GetAttribute("xiv-window") == 1 and not editing and not PlayerInCombat() then
        return false
    end
    if cur ~= "PICK" and (lt or rt) and not editing and h:GetAttribute("xiv-target-cycle") == 1 then
        ]] .. CHORD .. [[
        self:SetAttribute("useOnKeyDown", true)
        self:SetAttribute("macrotext", h:GetAttribute("xiv-target-next"))
        self:SetAttribute("type", down and "macro" or nil)
        return
    end
    self:SetAttribute("useOnKeyDown", false)
    self:SetAttribute("type", nil)
    if down then
        if cur ~= "PICK" then
            local l1 = held and held[h:GetAttribute("xiv-l1-index") or 0]
            local layer = not editing and h:GetAttribute("xiv-layer") == 1 and l1 and 1 or nil
            h:SetAttribute("xiv-picked", layer)
            h:SetAttribute("xiv-layer-on", layer)
            h:SetAttribute("xiv-r1-ticks", 0)
            h:SetAttribute("xiv-r1-lost", nil)
            h:SetAttribute("xiv-l1-ours", nil)
            h:SetAttribute("xiv-mode", "PICK")
            h:RunAttribute("xiv-apply")
            h:SetAttribute("state-xivtick", "tick")
            if layer and h:GetAttribute("xiv-consume") then
                self:SetAttribute("useOnKeyDown", true)
                self:SetAttribute("macrotext", h:GetAttribute("xiv-consume"))
                self:SetAttribute("type", "macro")
            end
        end
        return
    end
    if cur ~= "PICK" then
        return
    end
    local tap = not h:GetAttribute("xiv-picked")
        and (h:GetAttribute("xiv-r1-ticks") or 0) < (h:GetAttribute("xiv-holdticks") or 3)
    if tap and not (lt or rt) and not editing and h:GetAttribute("xiv-r1-step") ~= 1 then
        self:SetAttribute("macrotext", h:GetAttribute("xiv-r1-tap"))
        self:SetAttribute("type", "macro")
    elseif tap then
        h:RunAttribute("xiv-step", 1)
    end
    h:RunAttribute("xiv-unpick", lt, rt)
]]

local STEP = [[
    local step = ...
    local list = "all"
    if PlayerInCombat() then
        if self:GetAttribute("xiv-drawn-custom") == 1 then
            list = "drawn"
        end
    elseif self:GetAttribute("xiv-sheathed-custom") == 1 then
        list = "sheathed"
    end
    local prefix = "xiv-cycle-" .. list .. "-"
    local count = self:GetAttribute(prefix .. "n") or 0
    if count == 0 then
        return
    end

    local form = self:GetAttribute("xiv-formset") or 0
    local current = form > 0 and form or (self:GetAttribute("xiv-set") or 1)
    local nextSet = self:GetAttribute(prefix .. (step > 0 and 1 or count))
    for i = 1, count do
        if self:GetAttribute(prefix .. i) == current then
            nextSet = self:GetAttribute(prefix .. ((i - 1 + step) % count + 1))
        end
    end
    self:SetAttribute("xiv-formset", 0)
    self:SetAttribute("xiv-set", nextSet)
]]

local STEP_KEY = [[
    if not down then
        return
    end
    owner:RunAttribute("xiv-step", self:GetAttribute("xiv-step"))
    local mode = owner:GetAttribute("xiv-mode")
    if mode and mode ~= "none" and mode ~= "PICK" then
        owner:RunAttribute("xiv-apply")
    end
]]

local UNPICK = [[
    local lt, rt = ...
    local both = self:GetAttribute("xiv-first") == "R" and "RL" or "LR"
    local nextMode = (lt and rt and self:GetAttribute("xiv-lrbar") == 1 and both) or (lt and "L") or (rt and "R")
        or self:GetAttribute("xiv-latch") or "none"
    self:SetAttribute("xiv-layer-on", nil)
    self:SetAttribute("xiv-l1-ours", nil)
    self:SetAttribute("xiv-mode", nextMode)
    self:RunAttribute("xiv-apply")
]]

local LAYER_KEY = [[
    local h = owner
    h:SetAttribute("xiv-l1-ours", down and 1 or nil)
    if h:GetAttribute("xiv-mode") ~= "PICK" then
        return false
    end
    local layer = down and h:GetAttribute("xiv-layer") == 1 and h:GetAttribute("xiv-editing") ~= 1 and 1 or nil
    if layer ~= h:GetAttribute("xiv-layer-on") then
        h:SetAttribute("xiv-layer-on", layer)
        if layer then
            h:SetAttribute("xiv-picked", 1)
        end
        h:RunAttribute("xiv-apply")
    end
    return false
]]

local PICK = [[
    if not down then
        return
    end
    owner:SetAttribute("xiv-picked", 1)
    owner:SetAttribute("xiv-formset", 0)
    owner:SetAttribute("xiv-set", self:GetAttribute("xiv-pick"))
]]

local PRESS = [[
    if down then
        owner:RunAttribute("xiv-sync", "press")
        -- Clearing an override does not cancel the click already in flight.
        local mode = owner:GetAttribute("xiv-mode")
        if mode == "none" or mode == "PICK" then return false end
        owner:SetAttribute("xiv-used-L", 1)
        owner:SetAttribute("xiv-used-R", 1)
        local remap = nil
        local action = self:GetAttribute("action")
        if action then
            local kind, id = GetActionInfo(action)
            -- SYNC can change the slot before a second trigger click arrives.
            -- Frame handles do not survive RunAttribute arguments. Keep
            -- the button here and exchange only the action and unit values.
            local party = owner:GetFrameRef("party")
            local unit
            if party and (party:GetAttribute("xiv-pick") or party:GetAttribute("xiv-stale")) then
                unit = party:RunAttribute("xiv-route", kind, id)
                if unit == false then return false end
            end
            if unit or self:GetAttribute("unit") then
                self:SetAttribute("unit", unit)
                self:SetAttribute("checkselfcast", not unit)
                self:SetAttribute("checkfocuscast", not unit)
                self:SetAttribute("checkmouseovercast", not unit)
            end
            if kind == "flyout" then
                -- A group is never a cast or a delegated native popup click.
                if id and owner:GetAttribute("ap-ready-" .. id) then
                    owner:RunAttribute("ap-open", id, action, self:GetAttribute("ap-index"), mode)
                    if owner:GetAttribute("xiv-wxonce") == 1 and (mode == "WXL" or mode == "WXR") then
                        owner:RunAttribute("xiv-finish", mode)
                    end
                end
                return false
            elseif kind == "spell" and owner:GetAttribute("xiv-attackhold") == 1 and owner:GetAttribute("xiv-hold-" .. id) then
                remap = owner:GetAttribute("xiv-hold-" .. id)
            elseif kind == "spell" and owner:GetAttribute("xiv-autoattack") == 1 and not owner:GetAttribute("xiv-calm-" .. id)
                and IsSpellHarmful(id) and SecureCmdOptionParse("[@target,harm,nodead,nostealth] 1; 0") == "1" then
                remap = "xivharm"
                owner:GetFrameRef("xiv-cast"):SetAttribute("action", action)
            end
        end
        if owner:GetAttribute("xiv-wxonce") == 1 and (mode == "WXL" or mode == "WXR") then
            return remap, mode
        end
        return remap
    end
]]

local PRESS_AFTER = [[
    owner:RunAttribute("xiv-finish", message)
]]

local FINISH = [[
    local h, message = self, ...
    if h:GetAttribute("xiv-mode") ~= message then
        return
    end
    local side = message == "WXL" and "L" or "R"
    local pad = GetGamePadState()
    local held = pad and pad.buttons
    local index = h:GetAttribute(side == "L" and "xiv-lt-index" or "xiv-rt-index") or 0
    local nextMode = h:GetAttribute("xiv-latch") or "none"
    if held and held[index] then
        nextMode = side
    end
    h:SetAttribute("xiv-wxpress-" .. side, nil)
    h:SetAttribute("xiv-mode", nextMode)
    h:RunAttribute("xiv-apply")
]]

local function say(text)
    xiv.say("Cross hotbar: " .. text)
end

function crossbar.store()
    local db = xiv.charDB()
    if type(db.crossbar) ~= "table" then
        db.crossbar = {}
    end
    return db.crossbar
end

local function call(fn, ...)
    if type(fn) ~= "function" then
        return nil
    end
    local ok, a, b, c, d = pcall(fn, ...)
    if not ok then
        return nil
    end
    return a, b, c, d
end

local function nativeFirst()
    local api = rawget(_G, "C_GamepadUI")
    local first = api and call(api.GetFirstGamepadActionStorageSlotIndex)
    if type(first) == "number" and not xiv.isSecret(first) and first > 0 then
        return first
    end
    return nil
end

local function spareSlots(first)
    local list = {}
    for _, range in ipairs(crossbar.KEYBOARD) do
        for action = range[1], range[2] do
            if not first or action < first or action >= first + crossbar.NATIVE_SPAN then
                list[#list + 1] = action
            end
        end
    end
    return list
end

function crossbar.layout()
    local first = nativeFirst()
    local spare = spareSlots(first)
    local taken = 0
    local map = { native = first, sets = {}, extra = {} }
    for set = 1, crossbar.SETS do
        map.sets[set] = {}
        for _, side in ipairs(crossbar.SIDES) do
            map.sets[set][side] = {}
            for index = 1, crossbar.SLOTS do
                if first and set <= crossbar.NATIVE_SETS then
                    map.sets[set][side][index] = first + crossbar.NATIVE_PAGE * (set - 1) + crossbar.NATIVE_OFFSET[side]
                        + crossbar.NATIVE_ORDER[index]
                else
                    taken = taken + 1
                    map.sets[set][side][index] = spare[taken]
                end
            end
        end
    end
    for bar = 1, crossbar.EXTRA do
        map.extra[bar] = {}
        for index = 1, crossbar.SLOTS do
            if first then
                map.extra[bar][index] = first + crossbar.NATIVE_PAGE * (bar - 1) + crossbar.NATIVE_OFFSET.B
                    + crossbar.NATIVE_ORDER[index]
            else
                taken = taken + 1
                map.extra[bar][index] = spare[taken]
            end
        end
    end
    return map
end

function crossbar.slotMap()
    if not crossbar.map then
        crossbar.map = crossbar.layout()
    end
    return crossbar.map
end

function crossbar.slotFor(set, side, index)
    local sets = crossbar.slotMap().sets
    return sets[set] and sets[set][side] and sets[set][side][index]
end

function crossbar.extraSlot(bar, index)
    local extra = crossbar.slotMap().extra[bar]
    return extra and extra[index]
end

function crossbar.parseRoute(value, fallback)
    local step, cycleSide = crossbar.cycleRoute(value)
    if step then
        return (crossbar.baseSet() - 1 + step) % crossbar.SETS + 1, cycleSide
    end
    local text = tostring(value or "")
    local bar = tonumber(string.match(text, "^X(%d)$"))
    if bar and bar >= 1 and bar <= crossbar.EXTRA then
        return "X", bar
    end
    local set, side = string.match(text, "^(%d)([LR])$")
    set = tonumber(set)
    if set and set >= 1 and set <= crossbar.SETS then
        return set, side
    end
    if fallback then
        return crossbar.parseRoute(fallback)
    end
    return 1, "L"
end

function crossbar.routeTag(mode)
    if mode == "WXL" then
        return "wxl"
    end
    if mode == "WXR" then
        return "wxr"
    end
    if mode == "LR" then
        return "lr"
    end
    if mode == "RL" then
        return "rl"
    end
    return nil
end

function crossbar.cycleRoute(value)
    local direction, side = string.match(tostring(value or ""), "^([UD])([LR])$")
    if not direction then
        return nil, nil
    end
    return direction == "U" and 1 or -1, side
end

function crossbar.route(tag)
    local value = xiv.setting(crossbar.ROUTES[tag])
    local step, side = crossbar.cycleRoute(value)
    if step then return (crossbar.baseSet() - 1 + step) % crossbar.SETS + 1, side end
    return crossbar.parseRoute(value, crossbar.ROUTE_DEFAULTS[tag])
end

function crossbar.routeSlot(tag, index)
    local set, side = crossbar.route(tag)
    if set == "X" then
        return crossbar.extraSlot(side, index)
    end
    return crossbar.slotFor(set, side, index)
end

function crossbar.hasAction(action)
    if not action then
        return false
    end
    local api = rawget(_G, "C_ActionBar")
    local has = api and call(api.HasAction, action)
    if has == nil then
        has = call(rawget(_G, "HasAction"), action)
    end
    return not xiv.isSecret(has) and has and true or false
end

-- Distinguish an empty slot (nil) from an unreadable one (false). Never
-- infer that an action disappeared just because the API is unavailable.
function crossbar.actionInfo(action)
    if not action or type(GetActionInfo) ~= "function" then return false end
    local ok, kind, id, subType = pcall(GetActionInfo, action)
    if not ok or xiv.isSecret(kind) or xiv.isSecret(id) or xiv.isSecret(subType) then return false end
    if kind == nil then return nil end
    local text
    if kind == "macro" and type(GetActionText) == "function" then
        ok, text = pcall(GetActionText, action)
        if not ok or xiv.isSecret(text) then return false end
    end
    return kind, id, subType, text
end

function crossbar.pickupEntry(entry)
    if type(entry) ~= "table" then
        return
    end
    if entry.kind == "spell" then
        if C_Spell and C_Spell.PickupSpell then
            call(C_Spell.PickupSpell, entry.id)
        else
            call(rawget(_G, "PickupSpell"), entry.id)
        end
    elseif entry.kind == "item" then
        if C_Item and C_Item.PickupItem then
            call(C_Item.PickupItem, entry.id)
        else
            call(rawget(_G, "PickupItem"), entry.id)
        end
    elseif entry.kind == "macro" then
        call(rawget(_G, "PickupMacro"), entry.id)
    end
end

-- Some successful cursor APIs return nothing. The editor also verifies
-- the slot and cursor before committing the next step of a swap.
local function editCall(fn, action)
    if InCombatLockdown() or type(fn) ~= "function" then return false end
    local ok, result = pcall(fn, action)
    return ok and not xiv.isSecret(result) and result ~= false
end

function crossbar.place(action)
    return editCall(PlaceAction or (C_ActionBar and C_ActionBar.PutActionInSlot), action)
end

function crossbar.pickup(action)
    return editCall(PickupAction, action)
end

function crossbar.state()
    local header = crossbar.header
    if not header then
        return { mode = "none", set = crossbar.store().set or 1, form = 0, layer = false }
    end
    return {
        first = header:GetAttribute("xiv-first"),
        mode = header:GetAttribute("xiv-mode") or "none",
        layer = header:GetAttribute("xiv-mode") == "PICK" and header:GetAttribute("xiv-layer-on") == 1,
        set = header:GetAttribute("xiv-set") or 1,
        form = header:GetAttribute("xiv-formset") or 0,
        latch = header:GetAttribute("xiv-latch"),
        window = header:GetAttribute("xiv-window") == 1,
    }
end

function crossbar.baseSet()
    local state = crossbar.state()
    if state.form > 0 then
        return state.form
    end
    return state.set
end

function crossbar.onChange(fn)
    crossbar.listeners[#crossbar.listeners + 1] = fn
end

function crossbar.notify()
    for _, fn in ipairs(crossbar.listeners) do
        local ok, err = pcall(fn)
        if not ok and err ~= crossbar.lastError then
            crossbar.lastError = err
            xiv.say("Display error. " .. tostring(err))
        end
    end
end

local function sideHeld(state, side)
    local index = xiv.Pad.index(side == "L" and xiv.Pad.LEFT_TRIGGER or xiv.Pad.RIGHT_TRIGGER)
    return index and state.buttons[index] and true or false
end

local function stuckSides(mode)
    local state = C_GamePad.GetDeviceMappedState()
    if not state then
        return nil
    end
    local lt, rt = sideHeld(state, "L"), sideHeld(state, "R")
    if mode == "L" or mode == "WXL" then
        return not lt
    end
    if mode == "R" or mode == "WXR" then
        return not rt
    end
    return not lt and not rt
end

local function lostKeys(header, mode)
    if header:GetAttribute("ap-wheel") then return "" end
    local fight = InCombatLockdown()
    if header:GetAttribute("xiv-editing") == 1 and not fight then
        return ""
    end
    if header:GetAttribute("xiv-window") == 1 and not fight then
        return ""
    end
    local first = 1
    if (mode == "WXL" or mode == "WXR") and header:GetAttribute("xiv-wx8") ~= 1 then
        first = 5
    end
    local lost = {}
    for i = first, header:GetAttribute("xiv-nkeys") or 0 do
        local key = header:GetAttribute("xiv-key-" .. i .. "-1")
        local action = GetBindingAction(key, true)
        if action ~= "CLICK AstraPadPress" .. i .. ":LeftButton" then
            lost[#lost + 1] = key .. ">" .. action
        end
    end
    return table.concat(lost, " ")
end

local function watchStuck(self, elapsed)
    crossbar.watchClock = crossbar.watchClock + elapsed
    if crossbar.watchClock < crossbar.WATCH_EVERY then
        return
    end
    crossbar.watchClock = 0
    local header = crossbar.header
    local mode = header:GetAttribute("xiv-mode") or "none"
    if mode == "none" or mode == "PICK" or mode == header:GetAttribute("xiv-latch") then
        self:Hide()
        return
    end
    local logging = xiv.setting("eventLog")
    if logging then
        local lost = lostKeys(header, mode)
        if lost ~= crossbar.lostText then
            crossbar.lostText = lost
            xiv.Log.add("lost", mode .. " " .. lost)
        end
    end
    if not stuckSides(mode) then
        crossbar.stuckSince = nil
        crossbar.stuckLogged = false
        return
    end
    local now = GetTime()
    crossbar.stuckSince = crossbar.stuckSince or now
    if now - crossbar.stuckSince < crossbar.STUCK_AFTER then
        return
    end
    -- Log only once, but keep watching. Lockdown or a delayed emulated
    -- modifier can outlast the physical release and the last secure tick.
    if logging and not crossbar.stuckLogged then
        crossbar.stuckLogged = true
        xiv.Log.add("stuck", mode .. " " .. xiv.Log.held() .. " " .. xiv.Log.mods()
            .. " LT>" .. GetBindingAction(xiv.Pad.LEFT_TRIGGER, true) .. " RT>" .. GetBindingAction(xiv.Pad.RIGHT_TRIGGER, true)
            .. " lt#" .. tostring(header:GetAttribute("xiv-lt-index")) .. " rt#" .. tostring(header:GetAttribute("xiv-rt-index"))
            .. " window=" .. tostring(header:GetAttribute("xiv-window")) .. " fight=" .. tostring(InCombatLockdown()))
    end
    if not InCombatLockdown()
        and (header:GetAttribute("xiv-lt-index") or 0) > 0 and (header:GetAttribute("xiv-rt-index") or 0) > 0 then
        crossbar.stuckSince = nil
        SecureHandlerExecute(header, crossbar.UNSTICK)
    end
end

crossbar.watcher = CreateFrame("Frame")
crossbar.watcher:Hide()
crossbar.watcher:SetScript("OnUpdate", watchStuck)

local function nativeBar()
    local frame = rawget(_G, "GamepadMainActionBarFrame")
    local unit = frame and frame.PageUnit
    if type(unit) ~= "table" or type(unit.actionBars) ~= "table" then
        return "-"
    end
    for name, bar in pairs(unit.actionBars) do
        if bar == unit.activeBar then
            return name
        end
    end
    return "other"
end

local function logAttribute(name, value)
    if name == "xiv-press" or name == "xiv-mode" then
        xiv.Log.add(name, tostring(value) .. " " .. xiv.Log.held() .. " " .. xiv.Log.mods() .. " game bar " .. nativeBar())
        return
    end
    xiv.Log.add(name, value)
end

local function onAttribute(_, name, value)
    if (name == "ap-wheel" or name == "ap-choice" or name == "ap-denied") and xiv.SpellWheel then
        xiv.SpellWheel.changed(name, value)
        return
    end
    if not crossbar.WATCHED[name] then
        return
    end
    if xiv.setting("eventLog") then logAttribute(name, value) end
    if name == "xiv-mode" and value ~= "none" and value ~= "PICK" then
        crossbar.stuckSince, crossbar.stuckLogged, crossbar.watchClock = nil, false, 0
        crossbar.lostText = ""
        crossbar.watcher:Show()
    end
    if name == "xiv-set" and type(value) == "number" and value ~= crossbar.store().set then
        crossbar.store().set = value
    end
    if (name == "xiv-set" or name == "xiv-formset") and type(value) == "number"
        and value > crossbar.NATIVE_SETS and not crossbar.warnedShared then
        crossbar.warnedShared = true
        xiv.say("Sets 4–8 share keyboard action slots. Editing them also changes those bars.")
    end
    if crossbar.debug then
        say(name .. " = " .. tostring(value))
    end
    if name ~= "xiv-press" then
        crossbar.notify()
    end
end

local function makeButton(name, parent, snippet, after)
    local button = CreateFrame("Button", name, parent, "SecureActionButtonTemplate")
    button:RegisterForClicks("AnyDown", "AnyUp")
    SecureHandlerWrapScript(button, "OnClick", parent, snippet, after)
    return button
end

local function logUse(self, button, down)
    if down and xiv.setting("eventLog") then
        xiv.Log.add("use", self:GetName() .. " " .. tostring(button) .. " action " .. tostring(self:GetAttribute("action")) .. " " .. xiv.Log.held())
    end
end

function crossbar.build()
    if crossbar.built then
        return true
    end
    if InCombatLockdown() then
        return false
    end
    local header = CreateFrame("Frame", "AstraPadCrossbar", UIParent, "SecureHandlerStateTemplate")
    header:SetSize(1, 1)
    header:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -10, 10)
    header:SetAttribute("xiv-apply", APPLY)
    header:SetAttribute("xiv-trigger", TRIGGER_CORE)
    header:SetAttribute("xiv-finish", FINISH)
    header:SetAttribute("xiv-sync", SYNC)
    header:SetAttribute("xiv-unpick", UNPICK)
    header:SetAttribute("xiv-step", STEP)
    header:SetAttribute("_onstate-xivtick", TICK)
    header:SetAttribute("_onstate-xivform", FORM)
    header:SetAttribute("_onstate-xivmods", MODS)
    header:SetAttribute("_onstate-xivfight", FIGHT)
    header:SetAttribute("xiv-mode", "none")
    header:SetAttribute("xiv-mods", "none")
    header:SetAttribute("xiv-set", crossbar.store().set or 1)
    header:SetAttribute("xiv-formset", 0)
    header:SetAttribute("xiv-hold-" .. crossbar.ATTACK, "xivattack")
    header:SetAttribute("xiv-hold-" .. crossbar.SHOOT, "xivshoot")
    header:SetAttribute("xiv-calm-" .. crossbar.ATTACK, 1)
    header:SetAttribute("xiv-calm-" .. crossbar.SHOOT, 1)
    header:SetAttribute("xiv-calm-" .. crossbar.AUTO_SHOT, 1)
    for _, id in ipairs(crossbar.CALM) do
        header:SetAttribute("xiv-calm-" .. id, 1)
    end
    crossbar.header = header
    local cast = CreateFrame("Button", "AstraPadCast", header, "SecureActionButtonTemplate")
    cast:RegisterForClicks("AnyDown", "AnyUp")
    cast:SetAttribute("type", "action")
    cast:SetAttribute("useOnKeyDown", true)
    cast:SetAttribute("checkselfcast", true)
    cast:SetAttribute("checkfocuscast", true)
    cast:SetAttribute("checkmouseovercast", true)
    cast:HookScript("OnClick", logUse)
    header:SetFrameRef("xiv-cast", cast)
    for index = 1, crossbar.SLOTS do
        local press = makeButton("AstraPadPress" .. index, header, PRESS, PRESS_AFTER)
        press:SetAttribute("ap-index", index)
        press:SetAttribute("*type-xivharm", "macro")
        press:SetAttribute("*macrotext-xivharm", crossbar.START_ATTACK .. crossbar.CAST_CLICK)
        press:SetAttribute("*type-xivattack", "macro")
        press:SetAttribute("*macrotext-xivattack", crossbar.START_ATTACK)
        press:SetAttribute("*type-xivshoot", "macro")
        press:SetAttribute("*macrotext-xivshoot", "/cast !" .. (C_Spell.GetSpellName(crossbar.SHOOT) or "Shoot"))
        press:SetAttribute("type", "action")
        press:SetAttribute("useOnKeyDown", true)
        press:SetAttribute("checkselfcast", true)
        press:SetAttribute("checkfocuscast", true)
        press:SetAttribute("checkmouseovercast", true)
        header:SetFrameRef("xiv-press-" .. index, press)
        press:HookScript("OnClick", logUse)
        local pick = makeButton("AstraPadPick" .. index, header, PICK)
        pick:SetAttribute("xiv-pick", crossbar.PICK[index])
    end
    for _, side in ipairs(crossbar.SIDES) do
        local trigger = makeButton("AstraPadTrigger" .. side, header, TRIGGER)
        trigger:SetAttribute("xiv-side", side)
    end
    local setKey = makeButton("AstraPadSetKey", header, SETKEY)
    setKey:SetAttribute("useOnKeyDown", false)
    -- Keep all wrappers on our own buttons. Delegate to the game's real
    -- extra action and leave its original click scripts untouched.
    local duty = makeButton("AstraPadDuty", header, CHORD)
    duty:SetAttribute("type", "click")
    duty:SetAttribute("useOnKeyDown", true)
    crossbar.duty = duty
    makeButton("AstraPadLayerKey", header, LAYER_KEY)
    CreateFrame("Button", "AstraPadShortcutIdle", header, "SecureActionButtonTemplate")
    for _, step in ipairs(crossbar.STEPS) do
        local button = makeButton(step.name, header, STEP_KEY)
        button:SetAttribute("xiv-step", step.step)
    end
    RegisterStateDriver(header, "xivtick", "idle")
    RegisterStateDriver(header, "xivfight", "[combat] 1; 0")
    local guard = CreateFrame("Frame", "AstraPadGuard", header, "SecureHandlerStateTemplate")
    guard:SetAttribute("_onstate-xivguard", GUARD)
    RegisterStateDriver(guard, "xivguard", "[combat] watch; idle")
    crossbar.guard = guard
    header:HookScript("OnAttributeChanged", onAttribute)
    crossbar.built = true
    return true
end

function crossbar.setHasAction(set)
    for _, side in ipairs(crossbar.SIDES) do
        for index = 1, crossbar.SLOTS do
            if crossbar.hasAction(crossbar.slotFor(set, side, index)) then
                return true
            end
        end
    end
    return false
end

function crossbar.ticked(key)
    local ticked = {}
    for digit in tostring(xiv.setting(key) or ""):gmatch("%d") do
        ticked[tonumber(digit)] = true
    end
    return ticked
end

local function writeChanged(header, key, value)
    if header:GetAttribute(key) ~= value then header:SetAttribute(key, value) end
end

local function writeCycle(header, list, sets)
    local prefix = "xiv-cycle-" .. list .. "-"
    for index = 1, crossbar.SETS do
        writeChanged(header, prefix .. index, sets[index])
    end
    writeChanged(header, prefix .. "n", #sets)
end

local cyclePending, cycleQueued
function crossbar.configureCycle()
    local header = crossbar.header
    if not header then return false end
    if InCombatLockdown() then
        cyclePending = true
        return false
    end
    cyclePending = nil
    local drawn = crossbar.ticked("xhbDrawnSets")
    local sheathed = crossbar.ticked("xhbSheathedSets")
    local lists = { all = {}, drawn = {}, sheathed = {} }
    for set = 1, crossbar.SETS do
        if crossbar.setHasAction(set) then
            lists.all[#lists.all + 1] = set
            if drawn[set] then
                lists.drawn[#lists.drawn + 1] = set
            end
            if sheathed[set] then
                lists.sheathed[#lists.sheathed + 1] = set
            end
        end
    end
    for list, sets in pairs(lists) do
        writeCycle(header, list, sets)
    end
    return true
end

-- Moves, swaps and rank changes can report several slots in the same frame.
-- Re-read the final contents once. A full configure may have done it already.
local function flushCycle()
    if not crossbar.enabled or InCombatLockdown() then return end
    if cyclePending then
        crossbar.configureCycle()
        if xiv.SpellWheel then xiv.SpellWheel.prepare() end
    elseif xiv.SpellWheel then
        xiv.SpellWheel.flush()
    end
end

-- Slot and spell changes can arrive in either order in the same frame.
function crossbar.queueScan()
    if cycleQueued or InCombatLockdown() then return end
    cycleQueued = true
    C_Timer.After(0, function()
        cycleQueued = nil
        flushCycle()
    end)
end

local function slotsChanged()
    if not crossbar.enabled then return end
    cyclePending = true
    crossbar.queueScan()
end

function crossbar.tapMacro()
    local action = GetBindingAction(xiv.Pad.SET_KEY)
    local mapped = crossbar.TAP_MACROS[action]
    if mapped then
        return xiv.Keybinds.cycle(mapped)
    end
    local target, button = string.match(action, "^CLICK (.+):(.+)$")
    if target then
        return "/click " .. target .. " " .. button
    end
    return xiv.Keybinds.cycle(crossbar.TAP_DEFAULT)
end

function crossbar.tapFor(action)
    if not action or action.key == "setNext" then
        return crossbar.tapMacro()
    end
    xiv.Keybinds.prepare(action)
    return xiv.Controls.tapText(action) or crossbar.tapMacro()
end

crossbar.CYCLES = { nextEnemy = true, prevEnemy = true }

function crossbar.cyclesOnSetKey()
    if not xiv.setting("xhbTargetCycle") then
        return false
    end
    for _, entry in ipairs(xiv.Controls.generic(xiv.Controls.TRIGGER)) do
        if entry.action.key == "nextEnemy" and entry.key == xiv.Pad.SET_KEY then
            return true
        end
    end
    return false
end

function crossbar.triggerChords()
    local list = {}
    local cycle = xiv.setting("xhbTargetCycle")
    for _, entry in ipairs(xiv.Controls.generic(xiv.Controls.TRIGGER)) do
        local cycles = crossbar.CYCLES[entry.action.key]
        local onSetKey = entry.action.key == "nextEnemy" and entry.key == xiv.Pad.SET_KEY
        if not onSetKey and (cycle or not cycles) then
            list[#list + 1] = entry
        end
    end
    return list
end

local devicePending
local function writeIndices(header)
    devicePending = nil
    writeChanged(header, "xiv-lt-index", xiv.Pad.index(xiv.Pad.LEFT_TRIGGER) or 0)
    writeChanged(header, "xiv-rt-index", xiv.Pad.index(xiv.Pad.RIGHT_TRIGGER) or 0)
    writeChanged(header, "xiv-r1-index", xiv.Pad.index(xiv.Pad.SET_KEY) or 0)
    writeChanged(header, "xiv-l1-index", xiv.Pad.index(xiv.Keybinds.LAYER_MOD) or 0)
    -- A disconnect can erase the index before the recovery tick. End
    -- the picker without treating device loss as a tap or advancing sets.
    local mode = header:GetAttribute("xiv-mode")
    if mode == "PICK" and header:GetAttribute("xiv-r1-index") == 0 then
        SecureHandlerExecute(header, [[self:RunAttribute("xiv-unpick")]])
    elseif mode and mode ~= "none" and mode ~= header:GetAttribute("xiv-latch")
        and header:GetAttribute("state-xivtick") ~= "tick" then
        -- A press with no mapped index may have exhausted its last tick.
        header:SetAttribute("state-xivtick", "tick")
    end
end

function crossbar.configure()
    local header = crossbar.header
    if not header or InCombatLockdown() then
        return false
    end
    local activation = xiv.setting("xhbActivation")
    if activation ~= "hold" and activation ~= "toggle" and activation ~= "mixed" then
        activation = "hold"
    end
    header:SetAttribute("xiv-activation", activation)
    header:SetAttribute("xiv-wxhb", (xiv.setting("xhbWX") and activation == "hold") and 1 or 0)
    header:SetAttribute("xiv-wx8", xiv.setting("xhbWX8") and 1 or 0)
    header:SetAttribute("xiv-wxonce", xiv.setting("xhbWXOnce") and 1 or 0)
    header:SetAttribute("xiv-lrbar", (xiv.setting("xhbLR") and activation ~= "toggle") and 1 or 0)
    header:SetAttribute("xiv-setchange", xiv.setting("xhbSetChange") and 1 or 0)
    local tap = xiv.Controls.tapOf(xiv.Pad.SET_KEY)
    header:SetAttribute("xiv-r1-step", (tap and tap.key == "setNext") and 1 or 0)
    header:SetAttribute("xiv-r1-tap", crossbar.tapFor(tap))
    header:SetAttribute("xiv-target-cycle", crossbar.cyclesOnSetKey() and 1 or 0)
    header:SetAttribute("xiv-target-next", xiv.Keybinds.cycle(crossbar.TAP_DEFAULT))
    header:SetAttribute("xiv-autoattack", xiv.setting("xhbAutoAttack") and 1 or 0)
    header:SetAttribute("xiv-attackhold", xiv.setting("xhbAttackHold") and 1 or 0)
    local ticks = tonumber(xiv.setting("xhbTapTicks")) or 2
    header:SetAttribute("xiv-dtticks", math.max(2, math.min(5, math.floor(ticks))))
    header:SetAttribute("xiv-holdticks", crossbar.HOLD_TICKS)
    crossbar.map = crossbar.layout()
    for set = 1, crossbar.SETS do
        for _, side in ipairs(crossbar.SIDES) do
            for index = 1, crossbar.SLOTS do
                header:SetAttribute("xiv-slot-" .. set .. side .. "-" .. index, crossbar.slotFor(set, side, index))
            end
        end
    end
    for _, mode in ipairs(crossbar.ROUTED) do
        local tag = crossbar.routeTag(mode)
        local step, side = crossbar.cycleRoute(xiv.setting(crossbar.ROUTES[tag]))
        header:SetAttribute("xiv-ex-" .. mode .. "-cycle", step)
        header:SetAttribute("xiv-ex-" .. mode .. "-side", side)
        for index = 1, crossbar.SLOTS do
            header:SetAttribute("xiv-ex-" .. mode .. "-" .. index, crossbar.routeSlot(tag, index))
        end
    end
    header:SetAttribute("xiv-autoswitch", xiv.setting("xhbAutoSwitch") and 1 or 0)
    header:SetAttribute("xiv-drawn-custom", xiv.setting("xhbDrawnCustom") and 1 or 0)
    header:SetAttribute("xiv-sheathed-custom", xiv.setting("xhbSheathedCustom") and 1 or 0)
    crossbar.configureCycle()
    xiv.Pad.forget()
    writeIndices(header)
    header:SetAttribute("xiv-layer", xiv.Keybinds.layerOn() and 1 or 0)
    local modKeys = xiv.Pad.variants(xiv.Keybinds.LAYER_MOD)
    for v, name in ipairs(modKeys) do
        header:SetAttribute("xiv-mod-key-" .. v, name)
    end
    header:SetAttribute("xiv-nmod", #modKeys)
    xiv.Keybinds.configureShortcuts(header)
    local ntc = 0
    for _, entry in ipairs(crossbar.triggerChords()) do
        local kind, target = xiv.Keybinds.prepare(entry.action)
        if kind then
            if entry.action.macro and kind == "click" then
                local button = _G[target]
                if not button:GetAttribute("xiv-consumes-trigger") then
                    SecureHandlerWrapScript(button, "OnClick", header, CHORD)
                    button:SetAttribute("xiv-consumes-trigger", true)
                end
            end
            for _, key in ipairs(xiv.Pad.variants(entry.key)) do
                ntc = ntc + 1
                header:SetAttribute("xiv-tc-key-" .. ntc, key)
                header:SetAttribute("xiv-tc-cmd-" .. ntc, kind == "command" and target or nil)
                header:SetAttribute("xiv-tc-click-" .. ntc, kind == "click" and target or nil)
            end
        end
    end
    header:SetAttribute("xiv-ntc", ntc)
    local duty = xiv.Pad.variants(xiv.Pad.DUTY_KEY)
    for v, name in ipairs(duty) do
        header:SetAttribute("xiv-duty-key-" .. v, name)
    end
    header:SetAttribute("xiv-nduty", #duty)
    local extra = rawget(_G, "ExtraActionButton1")
    crossbar.duty:SetAttribute("clickbutton", extra)
    header:SetAttribute("xiv-duty", (xiv.setting("xhbDuty") and xiv.Pad.DUTY_KEY ~= "" and extra) and 1 or 0)
    local editKeys = xiv.Pad.variants(xiv.Pad.EDIT_KEY)
    for v, name in ipairs(editKeys) do
        header:SetAttribute("xiv-edit-key-" .. v, name)
    end
    header:SetAttribute("xiv-nedit", #editKeys)
    header:SetAttribute("xiv-edit", (xiv.setting("xhbEdit") and xiv.Pad.EDIT_KEY ~= "") and 1 or 0)
    local nvar = 0
    for i, key in ipairs(xiv.Pad.SLOT_KEYS) do
        local list = xiv.Pad.variants(key)
        for v, name in ipairs(list) do
            header:SetAttribute("xiv-key-" .. i .. "-" .. v, name)
        end
        nvar = #list
    end
    header:SetAttribute("xiv-nkeys", #xiv.Pad.SLOT_KEYS)
    header:SetAttribute("xiv-nvar", nvar)
    updateFormDriver()
    crossbar.modsDriver = xiv.Pad.modsDriver()
    crossbar.modifierMap = xiv.Pad.modifierMap()
    RegisterStateDriver(header, "xivmods", crossbar.modsDriver)
    if xiv.setting("eventLog") then
        xiv.Log.add("configure", xiv.Pad.status() .. "; forms " .. tostring(xiv.setting("xhbForms"))
            .. "; activation " .. tostring(xiv.setting("xhbActivation")))
    end
    return true
end

local function guardKey(guard, n, key, target, trigger)
    guard:SetAttribute("xiv-key-" .. n, key)
    guard:SetAttribute("xiv-click-" .. n, target)
    guard:SetAttribute("xiv-trigger-" .. n, trigger)
end

function crossbar.guardKeys(triggers, setKeys)
    local guard = crossbar.guard
    local count = 0
    for key, target in pairs(triggers) do
        count = count + 1
        guardKey(guard, count, key, target, true)
    end
    if setKeys then
        for key, target in pairs(setKeys) do
            count = count + 1
            guardKey(guard, count, key, target, nil)
        end
    end
    guard:SetAttribute("xiv-keys", count)
end

function crossbar.editorShown()
    local editor = rawget(_G, "GamepadActionBarEditFrame")
    return editor ~= nil and editor:IsShown()
end

function crossbar.editorChanged()
    if not crossbar.enabled then
        return
    end
    if InCombatLockdown() then
        crossbar.wanted = true
        return
    end
    crossbar.claim()
end

function crossbar.watchEditor()
    local editor = rawget(_G, "GamepadActionBarEditFrame")
    if crossbar.editorWatched or not editor then
        return
    end
    local bars = editor.PageUnit and editor.PageUnit.actionBars
    local button = bars and bars.topBar and bars.topBar:GetActionButtonByIndex(1)
    if not button then return end
    SecureHandlerWrapScript(button, "OnShow", crossbar.guard, EDITOR_SHOW)
    SecureHandlerWrapScript(button, "OnHide", crossbar.guard, EDITOR_HIDE)
    editor:HookScript("OnShow", crossbar.editorChanged)
    editor:HookScript("OnHide", crossbar.editorChanged)
    crossbar.editorWatched = true
end

-- Like XIV Forever, resolve normal actions by their WoW button names. The
-- hidden PageUnit can still have an expanded page selected after a release.
-- Keep a separate binding owner below the party, editor and held bar. Clearing
-- a trigger override then exposes the normal action even during combat.
local NORMAL_FACES = [[
    self:ClearBindings()
    if not self:GetAttribute("ap-enabled") then return end
    for i = 1, 3 do
        if self:GetAttribute("ap-page-" .. i) then return end
    end
    for i = 1, 4 do
        local key = "PAD" .. i
        local button = self:GetAttribute(key)
        if button then self:SetBindingClick(true, key, button) end
    end
    -- On a native page hide, restore the same priority order as a binding
    -- commit. A shoulder may come up while a trigger is still held.
    if ... then
        local bar = self:GetFrameRef("bar")
        local party = bar:GetFrameRef("party")
        if party and party:GetAttribute("xiv-pick") then party:RunAttribute("xiv-bind-pick") end
        if bar:GetAttribute("xiv-mode") ~= "none" or bar:GetAttribute("ap-wheel") then
            bar:RunAttribute("xiv-apply")
        end
    end
]]

local faceOwner, faceKeys, pages, facePending = nil, {}, {}, nil
local function watchShoulders(bars)
    -- A physical L1 can select the friendly page without ever sending a
    -- keyboard modifier. Yield to WoW for the duration of each native page.
    local changed
    for i, name in ipairs({"friendlyTargetingBar", "hostileTargetingBar", "shortcutsBar"}) do
        local page = bars[name]
        local button = page and call(page.GetActionButtonByIndex, page, crossbar.SLOTS)
        if button and not pages[i] and button.IsVisible and not xiv.ask(button.IsForbidden, button) then
            local flag = "ap-page-" .. i
            SecureHandlerWrapScript(button, "OnShow", faceOwner,
                'owner:SetAttribute("' .. flag .. '", 1) owner:ClearBindings()')
            SecureHandlerWrapScript(button, "OnHide", faceOwner,
                'owner:SetAttribute("' .. flag .. '", nil) owner:RunAttribute("ap-normal", true)')
            faceOwner:SetAttribute(flag, button:IsVisible() and 1 or nil)
            pages[i], changed = button, true
        end
    end
    return changed
end

local function readFaces()
    facePending = nil
    local frame = rawget(_G, "GamepadMainActionBarFrame")
    local bars = frame and frame.PageUnit and frame.PageUnit.actionBars
    local top = bars and bars.topBar
    local keys, changed = {}, nil
    if top and GetBindingKey then
        for i = 1, crossbar.SLOTS do
            local button = call(top.GetActionButtonByIndex, top, i)
            local target = button and xiv.ask(button.GetName, button)
            if type(target) == "string" and target ~= "" then
                for _, key in ipairs({GetBindingKey("GAMEPADACTIONBUTTON" .. i)}) do
                    if type(key) == "string" and key:match("^PAD[1-4]$") then
                        keys[key] = target
                    end
                end
            end
        end
    end
    if next(keys) then
        if not faceOwner then
            faceOwner = CreateFrame("Frame", "AstraPadNormalFaces", UIParent, "SecureHandlerBaseTemplate")
            faceOwner:SetFrameRef("bar", crossbar.header)
            faceOwner:SetAttribute("ap-normal", NORMAL_FACES)
        end
        changed = watchShoulders(bars)
    end
    local previous = faceKeys
    faceKeys = keys
    for i = 1, 4 do
        local key = "PAD" .. i
        if previous[key] ~= keys[key] then return true end
    end
    return changed
end

local function syncFaces(game)
    if not faceOwner then return end
    local enabled = crossbar.enabled and next(faceKeys) and not (xiv.Binds.observedFocus
        or xiv.Binds.observedBook or xiv.Binds.observedWheel or crossbar.editorShown()
        or (xiv.Options and xiv.Options.open) or (xiv.CrossbarEdit and xiv.CrossbarEdit.active))
    writeChanged(faceOwner, "ap-enabled", enabled and 1 or nil)
    for i = 1, 4 do
        local key = "PAD" .. i
        writeChanged(faceOwner, key, enabled and not game[key] and faceKeys[key] or nil)
    end
    SecureHandlerExecute(faceOwner, [[self:RunAttribute("ap-normal")]])
end
xiv.Binds.onCommit(syncFaces)

-- A short last line is easier to capture than the full binding stack.
function crossbar.faceStatus()
    local function destination(key)
        local binding = xiv.ask(GetBindingAction, key, true)
        if not binding or binding == "" then return "unbound" end
        local button = binding:match("^CLICK (.-):")
        if button and button == faceKeys[key] then return "normal" end
        return button or binding
    end
    return "Mode " .. crossbar.state().mode .. "  |  WoW " .. nativeBar()
        .. xiv.Pad.prompt("  |  {PAD1} ") .. destination("PAD1")
        .. xiv.Pad.prompt("  |  {PAD3} ") .. destination("PAD3")
end

function crossbar.claim()
    readFaces()
    crossbar.watchEditor()
    local keys = {}
    for _, field in ipairs(xiv.Pad.TRIGGER_FIELDS) do
        if xiv.Pad[field] ~= "" then
            for _, key in ipairs(xiv.Pad.allVariants(xiv.Pad[field])) do
                keys[key] = field == "LEFT_TRIGGER" and "AstraPadTriggerL" or "AstraPadTriggerR"
            end
        end
    end
    local setKeys
    if xiv.setting("xhbSetChange") and xiv.Pad.SET_KEY ~= "" then
        setKeys = {}
        for _, key in ipairs(xiv.Pad.allVariants(xiv.Pad.SET_KEY)) do
            setKeys[key] = "AstraPadSetKey"
        end
    end
    xiv.Binds.setClaim("xhb-triggers", not crossbar.editorShown() and keys or nil, false, true)
    xiv.Binds.claim("xhb-setkey", setKeys, true)
    crossbar.guardKeys(keys, setKeys)
end

function crossbar.setWindow(game)
    local header = crossbar.header
    if not header or not crossbar.enabled or InCombatLockdown() then
        return
    end
    local owned = xiv.Options and xiv.Options.open or false
    for _, key in ipairs(xiv.Pad.SLOT_KEYS) do
        if game[key] ~= nil then
            owned = true
        end
    end
    local value = owned and 1 or nil
    if header:GetAttribute("xiv-window") ~= value then
        header:SetAttribute("xiv-window", value)
    elseif header:GetAttribute("xiv-mode") == "none" and not header:GetAttribute("ap-wheel") then
        return
    end
    SecureHandlerExecute(header, [[
        if self:GetAttribute("xiv-window") and self:GetAttribute("xiv-mode") == "PICK"
            and self:GetAttribute("xiv-editing") ~= 1 then
            self:SetAttribute("xiv-picked", 1)
            self:RunAttribute("xiv-unpick")
        else
            self:RunAttribute("xiv-apply")
        end
    ]])
end

-- Keep native events and scripts intact. Never write addon flags to the
-- game's protected bar or change its visibility, parents or anchors.
function crossbar.hideNative(hide)
    local bar = rawget(_G, "GamepadMainActionBarFrame")
    if not bar or not bar.SetAlpha or InCombatLockdown() then return end
    local alpha = bar.GetAlpha and bar:GetAlpha() or 1
    if hide then
        if crossbar.restoreAlpha == nil then crossbar.restoreAlpha = alpha end
        if alpha ~= 0 then bar:SetAlpha(0) end
    elseif crossbar.restoreAlpha ~= nil then
        bar:SetAlpha(crossbar.restoreAlpha)
        crossbar.restoreAlpha = nil
    end
end

function crossbar.enable()
    if InCombatLockdown() then
        crossbar.wanted = true
        say("turns on after combat.")
        return false
    end
    crossbar.wanted = nil
    if not crossbar.build() then
        return false
    end
    crossbar.configure()
    crossbar.enabled = true
    if xiv.SpellWheel then xiv.SpellWheel.prepare() end
    crossbar.claim()
    crossbar.hideNative(true)
    crossbar.notify()
    return true
end

function crossbar.disable()
    if InCombatLockdown() then
        crossbar.wanted = false
        say("turns off after combat.")
        return false
    end
    crossbar.wanted = nil
    crossbar.enabled = false
    if faceOwner then
        faceOwner:SetAttribute("ap-enabled", nil)
        ClearOverrideBindings(faceOwner)
    end
    if xiv.SpellWheel then xiv.SpellWheel.disable() end
    cyclePending, devicePending, facePending = nil, nil, nil
    xiv.Binds.release("xhb-triggers", "xhb-setkey")
    if crossbar.header then
        crossbar.header:SetAttribute("xiv-latch", nil)
        crossbar.header:SetAttribute("xiv-layer-on", nil)
        crossbar.header:SetAttribute("xiv-l1-ours", nil)
        crossbar.header:SetAttribute("xiv-mode", "none")
        ClearOverrideBindings(crossbar.header)
        crossbar.guard:SetAttribute("xiv-keys", 0)
        crossbar.guard:SetAttribute("xiv-l1-keys", 0)
        ClearOverrideBindings(crossbar.guard)
    end
    crossbar.hideNative(false)
    crossbar.notify()
    return true
end

function crossbar.refresh()
    if not crossbar.enabled then
        return false
    end
    if InCombatLockdown() then
        crossbar.wanted = true
        return false
    end
    crossbar.wanted = nil
    crossbar.configure()
    if xiv.SpellWheel then xiv.SpellWheel.prepare() end
    crossbar.claim()
    crossbar.notify()
    return true
end

function crossbar.otherController()
    if not (C_AddOns and C_AddOns.IsAddOnLoaded) then
        return nil
    end
    for _, name in ipairs({ "ControllerForever", "GamepadXIV", "EasyControllerForever" }) do
        local ok, loaded = pcall(C_AddOns.IsAddOnLoaded, name)
        if ok and loaded then
            return name
        end
    end
    return nil
end

local function describeSlots()
    local map = crossbar.slotMap()
    local first = crossbar.slotFor(crossbar.NATIVE_SETS + 1, "L", 1)
    if map.native then
        return "sets 1-3 and the extra bars use the game's gamepad bar slots (from " .. map.native .. "), sets 4-8 keyboard bar slots from "
            .. tostring(first)
    end
    return "no gamepad bar slots found: every set uses keyboard bar slots from " .. tostring(crossbar.slotFor(1, "L", 1))
end

function crossbar.describe()
    local state = crossbar.state()
    local header = crossbar.header
    local lines = {
        (crossbar.enabled and "on" or "off") .. ", mode " .. state.mode .. ", set " .. tostring(state.set)
            .. (state.form > 0 and (" (form set " .. state.form .. ")") or "")
            .. (state.latch and (", locked " .. state.latch) or "") .. (state.window and ", a game window has the pad" or ""),
        "activation " .. tostring(xiv.setting("xhbActivation")) .. ", double tap " .. (xiv.setting("xhbWX") and "on" or "off")
            .. " (" .. tostring(xiv.setting("xhbTapTicks")) .. " checks), both-trigger bars " .. (xiv.setting("xhbLR") and "on" or "off")
            .. xiv.Pad.prompt(" ({PADLTRIGGER} then {PADRTRIGGER}  ") .. tostring(xiv.setting("xhbLRBar")) .. xiv.Pad.prompt(", {PADRTRIGGER} then {PADLTRIGGER}  ")
            .. tostring(xiv.setting("xhbRLBar")) .. ")",
        xiv.Pad.status() .. "; triggers held: " .. tostring(header and header:GetAttribute("xiv-mods") or "none"),
        describeSlots(),
        "Spell wheel  " .. (xiv.SpellWheel and xiv.SpellWheel.ready and "ready" or "unavailable"),
        xiv.Binds.describe(),
    }
    return lines
end

xiv.Binds.onCommit(crossbar.setWindow, true)

xiv.on("PLAYER_LOGIN", function()
    if xiv.setting("crossbar") then
        crossbar.enable()
    end
end)

local function bindingsChanged()
    if not crossbar.enabled then return end
    if InCombatLockdown() then
        facePending = true
        return
    end
    if readFaces() then xiv.Binds.commit() end
end

-- Pad.lua invalidates its physical index cache before these handlers run.
-- Reconnecting can also change the game's bindings for the normal buttons.
local function deviceChanged()
    if not crossbar.enabled then return end
    if InCombatLockdown() then
        devicePending = true
    elseif xiv.Pad.modifierMap() ~= crossbar.modifierMap then
        crossbar.refresh()
    else
        writeIndices(crossbar.header)
        bindingsChanged()
    end
end

xiv.on("PLAYER_REGEN_ENABLED", function()
    if crossbar.wanted == true then
        if crossbar.enabled then
            crossbar.refresh()
        else
            crossbar.enable()
        end
    elseif crossbar.wanted == false then
        crossbar.disable()
    end
    if crossbar.formsPending and crossbar.enabled then updateFormDriver() end
    if devicePending then
        -- The watcher may have cached an intermediate mapping during combat.
        xiv.Pad.forget()
        deviceChanged()
    end
    if facePending then bindingsChanged() end
    flushCycle()
end)

local function formListChanged()
    if crossbar.enabled and xiv.setting("xhbForms") then updateFormDriver() end
end
xiv.on("UPDATE_SHAPESHIFT_FORMS", formListChanged)
xiv.on("PLAYER_ENTERING_WORLD", formListChanged)
xiv.on("PLAYER_ENTERING_WORLD", bindingsChanged)

xiv.on("CVAR_UPDATE", function(_, name)
    if type(name) == "string" and name:lower():gsub("_", ""):find("^gamepademulate") then
        xiv.Pad.forget()
        deviceChanged()
    end
end)

xiv.on("UPDATE_BINDINGS", function()
    bindingsChanged()
    local header = crossbar.header
    if header and not InCombatLockdown() then
        header:SetAttribute("xiv-r1-tap", crossbar.tapFor(xiv.Controls.tapOf(xiv.Pad.SET_KEY)))
    end
end)

for _, event in ipairs({"GAME_PAD_CONNECTED", "GAME_PAD_DISCONNECTED", "GAME_PAD_CONFIGS_CHANGED", "GAME_PAD_ACTIVE_CHANGED"}) do
    xiv.on(event, deviceChanged)
end
xiv.on("ACTIONBAR_SLOT_CHANGED", slotsChanged)
