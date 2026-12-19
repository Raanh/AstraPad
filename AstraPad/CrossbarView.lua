local _, xiv = ...

local view = {}
xiv.CrossbarView = view

view.SIZE = 44
view.RISE_EXTRA = 5.5
view.LABEL_ROOM = 0.8
view.PLATE_PAD = 0.45
view.PLATE_EDGE = 0.9
view.LABEL_FONT = 0.29
view.LABEL_Y = 0.37
view.SET_FONT = 0.31
view.SET_NUMBER_FONT = 0.43
view.SET_Y = 0.36
view.SET_GAP = 0.12
view.BOX_STROKE = 0.39
view.BOX_FONT = 0.27
view.BOX_PAD = 0.3
view.BOX_MIN = 0.75
view.LINE_TOP = 0.45
view.LINE_BOTTOM = 1.65
view.LINE_WIDTH = 0.22
view.LOCK_Y = 1.9
view.LOCK_W = 0.34
view.LOCK_H = 0.41
view.HELP_FONT = 0.33
view.RECAST_FONT = 0.36
view.RECAST_LARGE = 0.52
view.COUNT_FONT = 0.34
view.HELP_ROWS = { 1.46, 0.97, 0.97, 0.49 }
view.HELP_SPREAD = { 0, -0.25, 0.25, 0 }
view.HELP_PILL_H = 0.75
view.HELP_PILL_PAD = 0.9
view.GUIDE_PIECE = 0.27
view.GUIDE_OFFSET = 0.21
view.GUIDE_SPOTS = { { 0, -1 }, { -1, 0 }, { 1, 0 }, { 0, 1 } }
view.PICK_NUMBER = 0.38
view.PICK_PIECE = 0.26
view.PICK_LABEL = 0.28
view.LEVEL_ACTIVE = 40
view.LEVEL_IDLE = 4
view.FADE_TIME = 0.12
view.GROW_TIME = 0.1
view.PLATE_TIME = 0.1
view.FLASH_TIME = 0.25
view.READY_TIME = 0.35
view.ANTS_RATE = 12
view.RANGE_SECONDS = 0.25
view.TEXTURES = xiv.MEDIA .. "Textures\\Crossbar\\"
view.FONT_CAPS = xiv.FONT_BODY
view.FONT_NUMBER = xiv.FONT_NUMBER
view.FONT_HELP = xiv.FONT_BODY
view.LABEL_COLOR = { 0.86, 0.86, 0.84 }
view.TINT_UNUSABLE = { 0.4, 0.4, 0.4 }
view.TINT_MANA = { 0.45, 0.55, 1 }
view.TINT_RANGE = { 0.85, 0.25, 0.25 }
view.SWIPE_GAME = { 0, 0, 0, 0.75 }
view.SWIPE = view.TEXTURES .. "IconSwipe"
view.MASK = xiv.MEDIA .. "Textures\\IconMask"
view.RECAST = {
    dark = view.TEXTURES .. "RecastDark",
    light = view.TEXTURES .. "RecastLight",
    edge = view.TEXTURES .. "RecastEdge",
    ready = view.TEXTURES .. "RecastReady",
}
view.CROSS = {
    file = "Cross", w = 512, h = 512,
    plate = { 0, 208, 0, 208 }, plateCap = 96,
    divider = { 211, 227, 4, 145 },
    box = { 242, 352, 0, 56 }, boxCap = 30, boxInset = { 13, 14, 13.5, 14.5 },
    pill = { 172, 488, 338, 400 }, pillCap = 72,
    current = { 243, 319, 58, 134 },
    unlocked = { 361, 399, 2, 47 },
    locked = { 401, 439, 2, 47 },
    dpad = { { 192, 224, 256, 288 }, { 160, 192, 256, 288 }, { 128, 160, 256, 288 }, { 224, 256, 256, 288 } },
    face = {
        Letters = { { 32, 64, 288, 320 }, { 0, 32, 288, 320 }, { 64, 96, 288, 320 }, { 96, 128, 288, 320 } },
        Shapes = { { 32, 64, 256, 288 }, { 0, 32, 256, 288 }, { 64, 96, 256, 288 }, { 96, 128, 256, 288 } },
        Generic = { { 128, 160, 288, 320 }, { 160, 192, 288, 320 }, { 192, 224, 288, 320 }, { 224, 256, 288, 320 } },
    },
}
-- Same physical north/west/east/south slots. Only the displayed letters
-- change for Nintendo controllers (X, Y, A, B).
local letters = view.CROSS.face.Letters
view.CROSS.face.Nintendo = { letters[2], letters[1], letters[4], letters[3] }
view.FRAME = {
    file = "Frame", w = 512, h = 512,
    frame = { 0, 96, 0, 96 },
    empty = { 384, 480, 0, 96 },
    flash = { 192, 288, 0, 96 },
    glow = { 0, 144, 96, 240 },
    ants = { left = 144, top = 96, cell = 96, columns = 3, frames = 9 },
    fit = { scale = 1.2, x = -0.1, y = 0.075 },
}
view.PICK_SPOTS = { { -1.55, -0.78 }, { -2.33, 0 }, { -0.77, 0 }, { -1.55, 0.78 }, { 1.55, -0.78 }, { 0.77, 0 }, { 2.33, 0 }, { 1.55, 0.78 } }
view.PICK_PIECES = { { -1.55, -0.3 }, { -1.85, 0 }, { -1.25, 0 }, { -1.55, 0.3 }, { 1.55, -0.3 }, { 1.25, 0 }, { 1.85, 0 }, { 1.55, 0.3 } }
view.PANEL = { pad = 16, zoom = 3, gap = 24 }
view.SAMPLE_SPELLS = { 133, 2136, 122, 116, 1953, 118, 2139, 12051, 1459, 5143, 120, 11426, 2948, 2120, 168, 1463 }
view.SAMPLE_OFFSET = { mainL = 0, mainR = 8, topL = 8, topR = 0 }
view.SAMPLE_RECASTS = {
    [2] = { time = 8, spent = 2 },
    [3] = { time = 25, spent = 12.5 },
    [5] = { time = 15, spent = 13.5 },
    [8] = { time = 480, spent = 48 },
}
view.slots = {}
view.groups = {}
view.anims = {}
view.fades = {}
view.ticker = nil
view.queued = false
view.antsFrame = 0
view.antsClock = 0
view.panel = nil

local crossbar = xiv.Crossbar

local recastFont = CreateFont("AstraPadRecastFont")
local recastLarge = CreateFont("AstraPadRecastFontLarge")

-- A button already managed by Masque keeps that skin. All other buttons can
-- switch themes in place, including the ones used by the options preview.
local function modern()
    return not view.masqued and xiv.Theme and xiv.Theme.modern() or false
end

local function themedFont(original)
    return modern() and xiv.Theme.font(original) or original
end

local function S(units)
    return units * view.SIZE
end

local function textFont(key, own)
    return xiv.fontOverride(key) or themedFont(own)
end

local function textScale(key)
    return xiv.setting(key) / 100
end

local function fontRecasts()
    local font, k = textFont("xhbRecastFont", view.FONT_NUMBER), textScale("xhbRecastSize")
    recastFont:SetFont(font, S(view.RECAST_FONT) * k, "OUTLINE")
    recastLarge:SetFont(font, S(view.RECAST_LARGE) * k, "OUTLINE")
end

local function fontCount(slot)
    slot.count:SetFont(textFont("xhbCountFont", view.FONT_NUMBER), S(view.COUNT_FONT) * textScale("xhbCountSize"),
        "OUTLINE")
end

local function clamped(key, low, high)
    local value = tonumber(xiv.setting(key)) or xiv.DEFAULTS[key]
    return math.max(low, math.min(high, value))
end

function view.measure()
    local g = {}
    g.modern = modern()
    g.skinKey = g.modern and xiv.Theme.skinKey() or "xiv"
    g.line = xiv.setting("xhbDoubleLayout") ~= "cross"
    g.size = clamped("xhbButton", 28, 80)
    g.gap = clamped("xhbButtonGap", 0, 30)
    g.grown = clamped("xhbSizeActive", 100, 130) / 100
    g.shrunk = clamped("xhbSizeInactive", 50, 100) / 100
    -- The top and bottom buttons sit in the space between the two
    -- horizontal buttons. Skinning a square icon needs no extra row.
    g.rise = g.gap + view.RISE_EXTRA
    g.spots = {
        { g.size + g.gap, 0 },
        { 0, (g.size + g.rise) / 2 },
        { 2 * (g.size + g.gap), (g.size + g.rise) / 2 },
        { g.size + g.gap, g.size + g.rise },
    }
    g.diamondW = 3 * g.size + 2 * g.gap
    g.diamondH = 2 * g.size + g.rise
    local growth = g.diamondW * (g.grown - 1)
    g.diamondGap = math.max(clamped("xhbDiamondGap", 0, 200), growth + 2)
    g.sideGap = math.max(clamped("xhbSideGap", 10, 400), growth + 2)
    g.sideW = 2 * g.diamondW + g.diamondGap
    g.bothW = 2 * g.diamondW + g.sideGap
    g.mainW = 2 * g.sideW + g.sideGap
    g.topScale = g.line and 1 or clamped("xhbXrossScale", 60, 100) / 100
    g.topWidth = g.sideW * g.topScale
    g.spread = g.line and clamped("xhbTopSpread", -200, 400) or clamped("xhbXrossSpread", 0, 180)
    g.topRise = clamped("xhbTopRise", -60, 200)
    if g.line then
        g.stripSize = math.floor(g.size * 0.66 + 0.5)
        g.stripGap = math.max(2, math.floor(g.gap * 0.66 + 0.5))
        g.stripWidth = 4 * g.stripSize + 3 * g.stripGap
        -- Reserve the strip's half-width at full growth, including the
        -- inward label offset. Keep the editor hint clear between banks.
        local half = g.stripWidth + (g.stripGap + 3) / 2
        local clearance = half * g.grown + g.size * (0.6 + 0.8)
        g.spread = math.max(g.spread - xiv.DEFAULTS.xhbTopSpread, clearance - (g.sideW + g.sideGap) / 2)
        g.topRise = g.topRise + g.size * 0.25
    end
    g.topRise = math.max(g.topRise, g.diamondH * (g.grown - 1) / 2 + 2)
    g.topHeight = g.stripSize or g.diamondH * g.topScale
    g.mainTop = g.topHeight + g.topRise
    g.mainY = g.mainTop + g.diamondH / 2
    g.topY = g.topHeight / 2
    g.middle = g.mainW / 2
    g.height = g.mainTop + g.diamondH + g.size * view.LABEL_ROOM
    g.mainL = { g.sideW / 2, g.mainY }
    g.mainR = { g.sideW + g.sideGap + g.sideW / 2, g.mainY }
    g.both = { g.middle, g.mainY }
    g.topL = { g.mainL[1] - g.spread, g.topY }
    g.topR = { g.mainR[1] + g.spread, g.topY }
    g.type = xiv.setting("xhbDisplayType") == 2 and 2 or 1
    g.key = table.concat({ g.size, g.gap, g.diamondGap, g.sideGap, g.spread, g.topRise, g.type,
        g.skinKey, g.line and 1 or 0, g.topScale }, ":")
    return g
end

local function coords(texture, sheet, rect)
    texture:SetTexCoord(rect[1] / sheet.w, rect[2] / sheet.w, rect[3] / sheet.h, rect[4] / sheet.h)
end

local function art(parent, layer, sheet, rect, sublevel)
    local texture = parent:CreateTexture(nil, layer, nil, sublevel or 0)
    texture:SetTexture(view.TEXTURES .. sheet.file)
    coords(texture, sheet, rect)
    texture:SetSnapToPixelGrid(false)
    texture:SetTexelSnappingBias(0)
    return texture
end

local function caps(parent, size)
    local label = parent:CreateFontString(nil, "OVERLAY")
    label:SetFont(themedFont(view.FONT_CAPS), size, "")
    label:SetTextColor(view.LABEL_COLOR[1], view.LABEL_COLOR[2], view.LABEL_COLOR[3])
    label:SetShadowColor(0, 0, 0, 0.9)
    label:SetShadowOffset(1, -1)
    return label
end

local function nine(parent, layer, sheet, rect, cap, edge)
    local l, r, t, b = rect[1], rect[2], rect[3], rect[4]
    local xs = { l, l + cap, r - cap, r }
    local ys = { t, t + cap, b - cap, b }
    local pieces = {}
    for row = 1, 3 do
        for col = 1, 3 do
            pieces[#pieces + 1] = art(parent, layer, sheet, { xs[col], xs[col + 1], ys[row], ys[row + 1] })
        end
    end
    pieces.edge = edge
    return pieces
end

local function layoutNine(pieces, parent, x, y, width, height)
    local e = math.min(pieces.edge, width / 2, height / 2)
    local xs = { x, x + e, x + width - e }
    local ws = { e, width - e * 2, e }
    local ys = { y, y + e, y + height - e }
    local hs = { e, height - e * 2, e }
    local index = 0
    for row = 1, 3 do
        for col = 1, 3 do
            index = index + 1
            local piece = pieces[index]
            piece:ClearAllPoints()
            piece:SetPoint("TOPLEFT", parent, "TOPLEFT", xs[col], -ys[row])
            piece:SetSize(math.max(0.01, ws[col]), math.max(0.01, hs[row]))
        end
    end
end

local function alphaNine(pieces, alpha)
    for index = 1, 9 do
        pieces[index]:SetAlpha(alpha)
        pieces[index]:SetShown(alpha > 0)
    end
end

local function three(parent, layer, sheet, rect, cap)
    local l, r, t, b = rect[1], rect[2], rect[3], rect[4]
    return {
        left = art(parent, layer, sheet, { l, l + cap, t, b }),
        middle = art(parent, layer, sheet, { l + cap, r - cap, t, b }),
        right = art(parent, layer, sheet, { r - cap, r, t, b }),
        ratio = cap / (b - t),
    }
end

local function layoutThree(slice, parent, x, y, width, height)
    local cap = math.min(width / 2, slice.ratio * height)
    slice.left:ClearAllPoints()
    slice.left:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    slice.left:SetSize(cap, height)
    slice.middle:ClearAllPoints()
    slice.middle:SetPoint("TOPLEFT", parent, "TOPLEFT", x + cap, -y)
    slice.middle:SetSize(math.max(0.01, width - cap * 2), height)
    slice.right:ClearAllPoints()
    slice.right:SetPoint("TOPLEFT", parent, "TOPLEFT", x + width - cap, -y)
    slice.right:SetSize(cap, height)
end

local function showThree(slice, shown)
    slice.left:SetShown(shown)
    slice.middle:SetShown(shown)
    slice.right:SetShown(shown)
end

local function animate(name, from, to, duration, apply, done)
    view.anims[name] = { from = from, to = to, start = GetTime(), duration = duration, apply = apply, done = done }
    apply(from)
    if view.driver then
        view.driver:Show()
    end
end

local function actionApi()
    return rawget(_G, "C_ActionBar")
end

local function apiFunction(name)
    local api = actionApi()
    if api and type(api[name]) == "function" then
        return api[name]
    end
    return rawget(_G, name)
end

local function texture(action)
    return xiv.ask(apiFunction("GetActionTexture"), action)
end

local function usable(action)
    local fn = apiFunction("IsUsableAction")
    if type(fn) ~= "function" then
        return true, false
    end
    local ok, isUsable, lacking = pcall(fn, action)
    if not ok or xiv.isSecret(isUsable) or xiv.isSecret(lacking) then
        return true, false
    end
    return isUsable, lacking
end

local function inRange(slot, unit)
    -- Match PartyNav's direct casts. Keep macros and offensive actions on
    -- the normal target. Never probe a friendly unit with C_Item in combat.
    local fn = apiFunction("IsActionInRange")
    if unit and slot.rangeID and slot.rangeHelpful == nil then
        local check
        if slot.rangeKind == "spell" then
            check = IsSpellHelpful or (C_Spell and C_Spell.IsSpellHelpful)
        elseif slot.rangeKind == "item" then
            check = IsHelpfulItem or (C_Item and C_Item.IsHelpfulItem)
        end
        slot.rangeHelpful = xiv.ask(check, slot.rangeID)
    end
    local value
    if unit and slot.rangeHelpful then
        value = xiv.ask(fn, slot.action, unit)
    else
        value = xiv.ask(fn, slot.action)
    end
    if value == nil then
        return nil
    end
    if value == 0 or value == false then
        return false
    end
    return true
end

local function isCurrent(action)
    local current = xiv.ask(apiFunction("IsCurrentAction"), action)
    local repeating = xiv.ask(apiFunction("IsAutoRepeatAction"), action)
    return (current or repeating) and true or false
end

local function actionSpell(action)
    local info = rawget(_G, "GetActionInfo")
    if type(info) ~= "function" then
        return nil
    end
    local ok, kind, id, subType = pcall(info, action)
    if not ok or xiv.isSecret(kind) or xiv.isSecret(id) or xiv.isSecret(subType) then
        return nil
    end
    if kind == "spell" then return id, kind, id end
    if kind == "item" then return nil, kind, id end
    if kind == "macro" and subType == "spell" then return id end
    return nil
end

local function overlayed(spell)
    local api = rawget(_G, "C_SpellActivationOverlay")
    if not spell or not api then
        return false
    end
    return xiv.ask(api.IsSpellOverlayed, spell) and true or false
end

-- The two Starlight sweeps use the same action. Read each API once and
-- fall back only for a widget that rejected the previous representation.
local function applyCooldown(main, reverse, method, ...)
    if main and pcall(main[method], main, ...) then main = nil end
    if reverse and pcall(reverse[method], reverse, ...) then reverse = nil end
    return main, reverse
end

local function setCooldown(cooldown, action, recast)
    local api = actionApi()
    if api and api.GetActionCooldownDuration and cooldown.SetCooldownFromDurationObject then
        local ok, duration = pcall(api.GetActionCooldownDuration, action)
        if ok and duration then
            cooldown, recast = applyCooldown(cooldown, recast, "SetCooldownFromDurationObject", duration)
            if not cooldown and not recast then return end
        end
    end
    if api and api.GetActionCooldown then
        local ok, info = pcall(api.GetActionCooldown, action)
        if ok and type(info) == "table" then
            cooldown, recast = applyCooldown(cooldown, recast, "SetCooldown", info.startTime, info.duration, info.modRate)
            if not cooldown and not recast then return end
        end
    end
    local legacy = rawget(_G, "GetActionCooldown")
    if type(legacy) == "function" then
        local ok, start, duration = pcall(legacy, action)
        if ok and start then
            cooldown, recast = applyCooldown(cooldown, recast, "SetCooldown", start, duration)
        end
    end
    if cooldown then cooldown:Clear() end
    if recast then recast:Clear() end
end

local function styleRecast(slot, sweep)
    local cooldown = slot.cooldown
    local recast = slot.recast
    slot.recastStyle = sweep
    if sweep then
        cooldown:SetSwipeTexture(view.RECAST.dark)
        cooldown:SetSwipeColor(1, 1, 1, 1)
        recast:SetSwipeTexture(view.RECAST.light)
        recast:SetSwipeColor(1, 1, 1, 1)
        recast:SetDrawEdge(true)
        recast:SetEdgeTexture(view.RECAST.edge)
        recast:SetUseCircularEdge(true)
        recast:Show()
        return
    end
    if slot.flat then
        cooldown:SetSwipeTexture("Interface\\Buttons\\WHITE8X8")
        cooldown:SetSwipeColor(0, 0.01, 0.03, 0.55)
    else
        cooldown:SetSwipeTexture(view.SWIPE)
        cooldown:SetSwipeColor(unpack(view.SWIPE_GAME))
    end
    recast:Clear()
    recast:Hide()
end

local function setCount(slot, action)
    local fn = apiFunction("GetActionDisplayCount")
    local text = nil
    if type(fn) == "function" then
        local ok, value = pcall(fn, action)
        if ok then
            text = value
        end
    end
    if not pcall(slot.count.SetText, slot.count, text or "") then
        slot.count:SetText("")
    end
end

local function actionName(action)
    local info = rawget(_G, "GetActionInfo")
    local ok, kind, id = pcall(info, action)
    if not ok or xiv.isSecret(kind) or xiv.isSecret(id) then
        return nil
    end
    local name = nil
    if kind == "spell" and C_Spell and C_Spell.GetSpellName then
        name = xiv.ask(C_Spell.GetSpellName, id)
    elseif kind == "item" and C_Item and C_Item.GetItemNameByID then
        name = xiv.ask(C_Item.GetItemNameByID, id)
    end
    if not name then
        name = xiv.ask(rawget(_G, "GetActionText"), action)
    end
    if type(name) ~= "string" or name == "" then
        return nil
    end
    return name
end

local function placeCountdown(slot, center)
    if not slot.countdown or slot.recastCenter == center then
        return
    end
    slot.recastCenter = center
    slot.cooldown:SetCountdownFont(center and "AstraPadRecastFontLarge" or "AstraPadRecastFont")
    slot.countdown:ClearAllPoints()
    if center then
        slot.countdown:SetPoint("CENTER", slot, "CENTER", 0, 0)
    else
        slot.countdown:SetPoint("BOTTOMLEFT", slot, "BOTTOMLEFT", view.SIZE * 0.04, view.SIZE * 0.02)
    end
end

local function setAnts(slot, frame)
    local ants = view.FRAME.ants
    local column = frame % ants.columns
    local row = math.floor(frame / ants.columns)
    local left = ants.left + column * ants.cell
    local top = ants.top + row * ants.cell
    local w, h = view.FRAME.w, view.FRAME.h
    slot.ants:SetTexCoord(left / w, (left + ants.cell) / w, top / h, (top + ants.cell) / h)
end

local animatedProcs = {}

local function setProc(slot, on)
    if on then
        if animatedProcs[slot] then return end
        animatedProcs[slot] = true
        setAnts(slot, view.antsFrame)
        slot.ants:Show()
        view.driver:Show()
    elseif animatedProcs[slot] then
        animatedProcs[slot] = nil
        slot.ants:Hide()
    end
end

local function setTint(slot, unit)
    local color = nil
    if slot.action and slot.filled then
        local ok, lacking = usable(slot.action)
        if lacking then
            color = view.TINT_MANA
        elseif not ok then
            color = view.TINT_UNUSABLE
        elseif inRange(slot, unit) == false then
            color = view.TINT_RANGE
        end
    end
    if color then
        slot.icon:SetVertexColor(color[1], color[2], color[3])
    else
        slot.icon:SetVertexColor(1, 1, 1)
    end
end

local function groupActions(group, map, base)
    local set, side = base, group.side
    if group.key == "both" then
        set, side = crossbar.route(crossbar.routeTag(view.bothMode or "LR"))
    elseif group.row == "top" then
        set, side = crossbar.route(group.side == "L" and "wxl" or "wxr")
    end
    if set == "X" then return map.extra[side] end
    return map.sets[set] and map.sets[set][side]
end

function view.locked()
    if xiv.setting("xhbLock") then
        return true
    end
    local settings = rawget(_G, "Settings")
    if type(settings) == "table" and type(settings.GetValue) == "function" then
        local ok, value = pcall(settings.GetValue, "lockActionBars")
        if ok and not xiv.isSecret(value) then
            return value and true or false
        end
    end
    return false
end

function view.canPickUp()
    if InCombatLockdown() then
        return false
    end
    if not view.locked() then
        return true
    end
    if xiv.setting("xhbLock") then
        return false
    end
    local modified = rawget(_G, "IsModifiedClick")
    if type(modified) ~= "function" then
        return false
    end
    local ok, held = pcall(modified, "PICKUPACTION")
    return ok and held and true or false
end

local function drop(slot)
    if not slot.action or not GetCursorInfo() or InCombatLockdown() or xiv.setting("xhbLock") then
        return
    end
    crossbar.place(slot.action)
    view.refreshSlots()
end

local function dragOff(slot)
    if not slot.action or not view.canPickUp() then
        return
    end
    crossbar.pickup(slot.action)
    view.refreshSlots()
end

local function onClick(slot)
    if GetCursorInfo() then
        drop(slot)
    end
end

local function onEnter(slot)
    if not slot.action or not slot.filled then
        return
    end
    GameTooltip:SetOwner(slot, "ANCHOR_TOP")
    pcall(GameTooltip.SetAction, GameTooltip, slot.action)
    GameTooltip:Show()
end

local function onLeave()
    GameTooltip:Hide()
end

local function fade(texture, peak, duration)
    texture.fadeStart = GetTime()
    texture.fadePeak = peak
    texture.fadeTime = duration
    texture:SetAlpha(peak)
    texture:Show()
    view.fades[texture] = true
    view.driver:Show()
end

local function onRecastDone(cooldown)
    local slot = cooldown:GetParent()
    if slot.recastStyle and slot.filled and slot:IsVisible() then
        fade(slot.ready, 1, view.READY_TIME)
    end
end

local function frameArt(slot, parent, layer, rect, sublevel)
    local size = view.SIZE
    local fit = view.FRAME.fit
    local region = art(parent, layer, view.FRAME, rect, sublevel)
    region:SetSize(size * fit.scale, size * fit.scale)
    region:SetPoint("TOPLEFT", slot, "TOPLEFT", size * fit.x, size * fit.y)
    return region
end

local function solid(parent, layer, level, r, g, b, a)
    local region = parent:CreateTexture(nil, layer, nil, level)
    xiv.Theme.solid(region, r, g, b, a)
    return region
end

local function surround(region, anchor, x, y)
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT", anchor, "TOPLEFT", -x, y)
    region:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", x, -y)
end

local function addSquare(slot)
    local skin = {}
    skin.rim = solid(slot, "BACKGROUND", -3, 0.02, 0.03, 0.05, 1)
    skin.edge = solid(slot, "BACKGROUND", -2, 0.19, 0.24, 0.28, 1)
    skin.edge:SetAllPoints()
    skin.fill = solid(slot, "BACKGROUND", -1, 0.04, 0.055, 0.075, 1)
    skin.fill:SetAllPoints(slot.icon)
    skin.hover = solid(slot, "HIGHLIGHT", 0, 1, 1, 1, 0.2)
    skin.hover:SetAllPoints(slot.icon)
    skin.flash = solid(slot.top, "OVERLAY", 1, 1, 1, 1, 0.5)
    skin.flash:SetAllPoints(slot.icon)
    skin.flash:Hide()
    skin.badge = solid(slot.top, "OVERLAY", 2, 0.025, 0.04, 0.065, 0.9)
    skin.badge:SetSize(16, 16)
    skin.key = art(slot.top, "OVERLAY", view.CROSS, view.CROSS.dpad[1], 3)
    skin.key:SetSize(14, 14)
    skin.key:SetPoint("CENTER", skin.badge, "CENTER")
    slot.skin = skin
end

-- Light the same art in place for held/current/proc feedback. A rectangular
-- accent outside the artwork leaves a second edge at the clipped corners.
local function ringTexture(parent, level)
    local region = parent:CreateTexture(nil, "ARTWORK", nil, level)
    region:SetSnapToPixelGrid(false)
    region:SetTexelSnappingBias(0)
    region:Hide()
    return region
end

-- Classic uses different ring art when a slot is empty.
local function quickslot(slot)
    local skin = slot.skin
    local filled = slot.filled and true or false
    if skin.classicFilled == filled then return end
    skin.classicFilled = filled
    local path = filled and "Interface\\Buttons\\UI-Quickslot2" or "Interface\\Buttons\\UI-Quickslot"
    local ok, loaded = pcall(skin.ring.SetTexture, skin.ring, path)
    skin.native = ok and loaded ~= false
    skin.ring:SetShown(skin.native)
    if skin.native and skin.ringGlow then skin.ringGlow:SetTexture(path) end
end

local function paintAtlas(region, atlas)
    local ok, loaded = pcall(region.SetAtlas, region, atlas)
    return ok and loaded ~= false
end

local function paintRing(region, atlas, key)
    region:SetTexCoord(0, 1, 0, 1)
    local eui = key == "blizzard" and rawget(_G, "EllesmereUI")
    if type(eui) == "table" and type(eui.StockAtlas) == "function" then
        local ok, loaded = pcall(eui.StockAtlas, region, atlas)
        if ok and loaded ~= false then return true, true end
        region:SetTexCoord(0, 1, 0, 1)
    end
    return paintAtlas(region, atlas), false
end

local function stockRing(slot, key, iconSize)
    local skin = slot.skin
    skin.native = false
    if skin.masked then
        slot.icon:RemoveMaskTexture(skin.roundMask)
        if skin.fill then
            skin.fill:RemoveMaskTexture(skin.roundMask)
            skin.hover:RemoveMaskTexture(skin.roundMask)
        end
        skin.roundMask:Hide()
        skin.masked = nil
    end
    if skin.ring then skin.ring:Hide() end
    if skin.ringGlow then skin.ringGlow:Hide() end
    if key == "ellesmere" or key == "xiv" then return end

    -- The editor points at a single icon in a larger window. Real action
    -- slots have a dedicated top layer above their cooldown.
    local anchor = iconSize and slot.icon or slot
    local ring = skin.ring or ringTexture(slot.top or slot, 2)
    skin.ring = ring
    ring:ClearAllPoints()
    ring:SetVertexColor(1, 1, 1)
    if not iconSize and not skin.ringGlow then
        skin.ringGlow = ringTexture(slot.top, 3)
        skin.ringGlow:SetAllPoints(ring)
        skin.ringGlow:SetBlendMode("ADD")
    end
    local size = iconSize or view.SIZE
    if key == "classic" then
        -- StockAtlas can leave custom sheet coordinates on either texture.
        ring:SetTexCoord(0, 1, 0, 1)
        if skin.ringGlow then skin.ringGlow:SetTexCoord(0, 1, 0, 1) end
        ring:SetPoint("CENTER", anchor, "CENTER", 0, -size / 36)
        ring:SetSize(size * 66 / 36, size * 66 / 36)
        skin.classicFilled = nil
        quickslot(slot)
        return
    end

    local atlas = "UI-HUD-ActionBar-IconFrame"
    if not (C_Texture and xiv.ask(C_Texture.GetAtlasInfo, atlas)) then return end
    local maskAtlas = atlas .. "-Mask"
    local info = xiv.ask(C_Texture.GetAtlasInfo, maskAtlas)
    if type(info) ~= "table" then return end
    local mask = skin.roundMask or slot:CreateMaskTexture()
    skin.roundMask = mask
    mask:Hide()
    if not paintAtlas(mask, maskAtlas) then return end
    local loaded, retail = paintRing(ring, atlas, key)
    if not loaded then return end
    if skin.ringGlow and not paintRing(skin.ringGlow, atlas, key) then return end
    if key == "blizzard" and not retail then ring:SetVertexColor(0.73, 0.88, 1) end
    -- The stock frame has an extra column of padding on the right. Align
    -- its origin with the full-size button and center only the icon mask.
    ring:SetSize(size * 46 / 45, size)
    ring:SetPoint("TOPLEFT", anchor, "TOPLEFT", 0, 0)
    mask:SetSize((info.width or 45) * size / 45, (info.height or 45) * size / 45)
    mask:ClearAllPoints()
    mask:SetPoint("CENTER", anchor, "CENTER")
    mask:Show()
    slot.icon:AddMaskTexture(mask)
    if skin.fill then
        skin.fill:AddMaskTexture(mask)
        skin.hover:AddMaskTexture(mask)
    end
    skin.masked = true
    skin.native = true
    ring:Show()
end

local function styleSquare(slot, key)
    local skin = slot.skin
    skin.rim:SetShown(not skin.native)
    skin.edge:SetShown(not skin.native)
    if skin.ringGlow then skin.ringGlow:Hide() end
    -- Keep the controller hint inside the trim, including its cut corners.
    local pad = skin.native and 3 or 0
    skin.badge:ClearAllPoints()
    skin.badge:SetPoint("BOTTOMRIGHT", slot.icon, "BOTTOMRIGHT", -pad, pad)
    if key == "ellesmere" then
        xiv.Theme.solid(skin.fill, 0.04, 0.055, 0.075, 1)
        xiv.Theme.solid(skin.badge, 0.025, 0.04, 0.065, 0.9)
        slot.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    else
        xiv.Theme.solid(skin.badge, xiv.Theme.background())
        slot.icon:SetTexCoord(0, 1, 0, 1)
        if skin.native then
            xiv.Theme.solid(skin.fill, 0, 0, 0, 0.5)
        else
            xiv.Theme.solid(skin.fill, xiv.Theme.background())
        end
    end
    if skin.native then
        slot.icon:ClearAllPoints()
        slot.icon:SetAllPoints(slot)
    elseif skin.pixel then
        surround(skin.rim, slot, skin.pixel, skin.pixel)
        surround(slot.icon, slot, -skin.pixel, -skin.pixel)
    end
end

-- Use the same slot and cooldown frames for every look. Reset the swipe
-- and pending effects without ever touching the slot action.
local function styleSlot(slot, flat, key)
    if slot.skinKey == key or (not flat and not slot.flat) then return end
    if flat and not slot.skin then addSquare(slot) end
    local skin = slot.skin
    if not slot.flat then slot.icon:RemoveMaskTexture(slot.mask) end
    stockRing(slot, key)
    slot.skinKey = key
    for _, texture in ipairs({slot.flash, skin.flash, slot.ready}) do
        view.fades[texture] = nil
        texture:Hide()
    end
    slot.flat, slot.recastStyle, slot.edgeState = flat, nil, nil
    slot.highlight:SetShown(not flat)
    slot.frame:SetShown(not flat and slot.filled or false)
    slot.empty:SetShown(not flat and not slot.filled)
    setProc(slot, false)
    slot.current:Hide()
    skin.fill:SetShown(flat)
    skin.hover:SetShown(flat)
    skin.key:Hide()
    skin.badge:Hide()
    slot.count:ClearAllPoints()
    if flat then
        skin.pixel = nil
        styleSquare(slot, key)
        slot.count:SetPoint("TOPRIGHT", slot, "TOPRIGHT", -2, -2)
    else
        skin.rim:Hide()
        skin.edge:Hide()
        slot.icon:ClearAllPoints()
        slot.icon:AddMaskTexture(slot.mask)
        slot.icon:SetAllPoints()
        slot.icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)
        slot.count:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -view.SIZE * 0.03, view.SIZE * 0.03)
    end
end

local function squareEdge(slot, current, proc)
    if slot.skinKey == "classic" then
        local native = slot.skin.native
        quickslot(slot)
        if native ~= slot.skin.native then
            styleSquare(slot, "classic")
            slot.edgeState = nil
        end
    end
    local state = proc and "proc" or current and "current" or slot.group.lit and "held" or "idle"
    if slot.edgeState == state then return end
    slot.edgeState = state
    local r, g, b = 0.19, 0.24, 0.28
    if proc then
        r, g, b = 1, 0.75, 0.12
    elseif current then
        r, g, b = 1, 1, 1
    elseif slot.group.lit then
        r, g, b = xiv.Theme.accent()
    elseif slot.skinKey ~= "ellesmere" then
        r, g, b = xiv.Theme.edge()
    end
    if slot.skin.native then
        local glow = slot.skin.ringGlow
        glow:SetShown(state ~= "idle")
        if state ~= "idle" then glow:SetVertexColor(r, g, b) end
        return
    end
    xiv.Theme.solid(slot.skin.edge, r, g, b, 1)
    if state ~= "idle" and slot.skinKey ~= "ellesmere" then
        xiv.Theme.solid(slot.skin.rim, r, g, b, 1)
    else
        xiv.Theme.solid(slot.skin.rim, 0.02, 0.03, 0.05, 1)
    end
end

local function squareHints(group, guide)
    local faces = view.CROSS.face[xiv.Pad.style()] or view.CROSS.face.Letters
    local hints = guide and (not group.strip or group.lit)
    local pixel = 1
    if GetPhysicalScreenSize then
        local _, h = GetPhysicalScreenSize()
        if h and h > 0 then
            pixel = UIParent:GetHeight() * UIParent:GetEffectiveScale() / (h * group.slots[1]:GetEffectiveScale())
        end
    end
    for i, slot in ipairs(group.slots) do
        local skin = slot.skin
        if skin.pixel ~= pixel then
            skin.pixel = pixel
            if not skin.native then
                surround(skin.rim, slot, pixel, pixel)
                surround(slot.icon, slot, -pixel, -pixel)
            end
        end
        skin.badge:SetShown(hints)
        skin.key:SetShown(hints)
        if hints then
            coords(skin.key, view.CROSS, i <= 4 and view.CROSS.dpad[i] or faces[i - 4])
        end
    end
end

local function badge(text, on, active)
    if not on then
        if text.rim then
            text.rim:Hide()
            text.fill:Hide()
        end
        text:SetTextColor(unpack(view.LABEL_COLOR))
        return
    end
    if not text.rim then
        local parent = text:GetParent()
        text.rim = solid(parent, "BACKGROUND", 3, 0.3, 0.35, 0.4, 1)
        text.fill = solid(parent, "BACKGROUND", 4, 0.07, 0.1, 0.13, 0.94)
        surround(text.rim, text, 7, 4)
        surround(text.fill, text, 6, 3)
    end
    text.rim:Show()
    text.fill:Show()
    local stock = xiv.Theme.skinKey() ~= "ellesmere"
    if stock then
        xiv.Theme.solid(text.fill, xiv.Theme.background())
    else
        xiv.Theme.solid(text.fill, 0.07, 0.1, 0.13, 0.94)
    end
    if active then
        local r, g, b = xiv.Theme.accent()
        xiv.Theme.solid(text.rim, r, g, b, 1)
        text:SetTextColor(r, g, b)
    else
        if stock then xiv.Theme.solid(text.rim, xiv.Theme.edge())
        else xiv.Theme.solid(text.rim, 0.3, 0.35, 0.4, 1) end
        text:SetTextColor(0.9, 0.94, 0.98)
    end
end

local function makeSlot(board, group, cluster, index)
    local size = view.SIZE
    local slot = CreateFrame("Button", nil, cluster)
    slot:SetSize(size, size)
    slot:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    slot:RegisterForDrag("LeftButton")
    slot.group = group
    slot.index = index
    slot.empty = frameArt(slot, slot, "BACKGROUND", view.FRAME.empty)
    slot.icon = slot:CreateTexture(nil, "ARTWORK")
    slot.icon:SetAllPoints()
    slot.icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)
    slot.highlight = frameArt(slot, slot, "HIGHLIGHT", view.FRAME.flash)
    slot.highlight:SetBlendMode("ADD")
    slot.highlight:SetAlpha(0.35)
    slot.recast = CreateFrame("Cooldown", nil, slot, "CooldownFrameTemplate")
    slot.recast:SetAllPoints(slot.icon)
    slot.recast:SetDrawBling(false)
    slot.recast:SetHideCountdownNumbers(true)
    slot.recast:SetReverse(true)
    slot.recast:Hide()
    slot.cooldown = CreateFrame("Cooldown", nil, slot, "CooldownFrameTemplate")
    slot.cooldown:SetAllPoints(slot.icon)
    slot.cooldown:SetDrawBling(false)
    slot.cooldown:SetSwipeColor(unpack(view.SWIPE_GAME))
    slot.cooldown:SetCountdownFont("AstraPadRecastFont")
    slot.cooldown:SetScript("OnCooldownDone", onRecastDone)
    slot.countdown = slot.cooldown.GetCountdownFontString and slot.cooldown:GetCountdownFontString()
    slot.top = CreateFrame("Frame", nil, slot)
    slot.top:SetAllPoints()
    slot.frame = frameArt(slot, slot.top, "ARTWORK", view.FRAME.frame)
    slot.mask = slot:CreateMaskTexture()
    slot.mask:SetTexture(view.MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    slot.mask:SetAllPoints(slot.frame)
    slot.icon:AddMaskTexture(slot.mask)
    slot.ready = slot:CreateTexture(nil, "OVERLAY")
    slot.ready:SetAllPoints()
    slot.ready:SetTexture(view.RECAST.ready)
    slot.ready:SetBlendMode("ADD")
    slot.ready:AddMaskTexture(slot.mask)
    slot.ready:Hide()
    slot.current = art(slot.top, "OVERLAY", view.FRAME, view.FRAME.glow, 1)
    slot.current:SetSize(size * 1.8, size * 1.8)
    slot.current:SetPoint("CENTER", slot, "CENTER", 0, size * 0.01)
    slot.current:SetBlendMode("ADD")
    slot.current:Hide()
    slot.ants = frameArt(slot, slot.top, "OVERLAY", view.FRAME.frame, 2)
    slot.ants:Hide()
    slot.flash = frameArt(slot, slot.top, "OVERLAY", view.FRAME.flash, 3)
    slot.flash:SetBlendMode("ADD")
    slot.flash:Hide()
    slot.count = slot.top:CreateFontString(nil, "OVERLAY")
    fontCount(slot)
    slot.count:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -size * 0.03, size * 0.03)
    slot:SetScript("OnReceiveDrag", drop)
    slot:SetScript("OnDragStart", dragOff)
    slot:SetScript("OnClick", onClick)
    slot:SetScript("OnEnter", onEnter)
    slot:SetScript("OnLeave", onLeave)
    board.slots[#board.slots + 1] = slot
    group.slots[index] = slot
    cluster.slots[#cluster.slots + 1] = slot
    return slot
end

local function makeCluster(board, group, index)
    local cluster = CreateFrame("Frame", nil, group)
    cluster.group = group
    cluster.slots = {}
    for spot = 1, 4 do
        makeSlot(board, group, cluster, (index - 1) * 4 + spot)
    end
    cluster.guideFrame = CreateFrame("Frame", nil, cluster)
    cluster.guideFrame:SetAllPoints()
    cluster.guide = {}
    for spot = 1, 4 do
        local piece = art(cluster.guideFrame, "ARTWORK", view.CROSS, view.CROSS.dpad[1])
        cluster.guide[spot] = piece
    end
    cluster.guideFrame:Hide()
    group.clusters[index] = cluster
    return cluster
end

local function makeGroup(board, key, row, side, parent)
    local group = CreateFrame("Frame", nil, parent)
    group.key, group.row, group.side = key, row, side
    group.slots = {}
    group.clusters = {}
    group.spot = { 1, 2 }
    group.plate = nine(group, "BACKGROUND", view.CROSS, view.CROSS.plate, view.CROSS.plateCap, S(view.PLATE_EDGE))
    alphaNine(group.plate, 0)
    group.plate2 = nine(group, "BACKGROUND", view.CROSS, view.CROSS.plate, view.CROSS.plateCap, S(view.PLATE_EDGE))
    alphaNine(group.plate2, 0)
    group.plateAlpha = 0
    group.grow = 1
    makeCluster(board, group, 1)
    makeCluster(board, group, 2)
    if row == "main" or row == "top" then
        group.label = caps(group, S(view.LABEL_FONT))
        group.label:SetShown(row == "main")
    end
    group.helpFrame = CreateFrame("Frame", nil, group)
    group.help = {}
    for index = 1, 8 do
        local line = {}
        line.pill = three(group.helpFrame, "BACKGROUND", view.CROSS, view.CROSS.pill, view.CROSS.pillCap)
        line.text = group.helpFrame:CreateFontString(nil, "OVERLAY")
        line.text:SetFont(themedFont(view.FONT_HELP), S(view.HELP_FONT), "")
        line.text:SetTextColor(1, 1, 1)
        line.text:SetShadowColor(0, 0.1, 0.25, 1)
        line.text:SetShadowOffset(1, -1)
        line.text:SetWordWrap(false)
        group.help[index] = line
    end
    group.helpFrame:Hide()
    board.groups[key] = group
    return group
end

local function layoutGroup(group, g)
    local width = group.key == "both" and g.bothW or g.sideW
    local strip = g.line and group.row == "top"
    local height = strip and g.topHeight or g.diamondH
    -- Scale the whole upper bank around its holder so button art, charges,
    -- cooldowns, drag targets and the active-side animation stay aligned.
    group.baseScale = group.row == "top" and g.topScale or 1
    group:SetScale(group.baseScale)
    group.strip, group.height = strip, height
    group.width = width
    group.centers = { g.diamondW / 2, width - g.diamondW / 2 }
    group.split = g.type == 2 and group.row == "main"
    if group.split and group.side == "L" then
        group.centers = { g.diamondW / 2, g.sideW + g.sideGap + g.diamondW / 2 }
    elseif group.split then
        group.centers = { -g.sideGap - g.diamondW / 2, g.sideW - g.diamondW / 2 }
    end
    if strip then
        local offset = (g.stripWidth + g.stripGap + 3) / 2
        local center = width / 2 + (group.side == "L" and 1 or -1) * g.size * 0.6
        group.centers = { center - offset, center + offset }
        group.stripCenter = center
    end
    group:SetSize(width, height)
    local scale = (strip and g.stripSize or g.size) / view.SIZE
    for _, cluster in ipairs(group.clusters) do
        cluster:SetSize(strip and g.stripWidth or g.diamondW, height)
        for spot, slot in ipairs(cluster.slots) do
            local pos = g.spots[spot]
            local x = strip and (spot - 1) * (g.stripSize + g.stripGap) or pos[1]
            local y = strip and 0 or pos[2]
            styleSlot(slot, g.modern, g.skinKey)
            slot:SetScale(scale)
            slot:ClearAllPoints()
            slot:SetPoint("TOPLEFT", cluster, "TOPLEFT", x / scale, -y / scale)
        end
        local size = strip and g.stripSize * 0.4 or g.size * view.GUIDE_PIECE
        local offset = g.size * view.GUIDE_OFFSET
        for spot, piece in ipairs(cluster.guide) do
            local dir = view.GUIDE_SPOTS[spot]
            piece:SetSize(size, size)
            piece:ClearAllPoints()
            if strip then
                -- A line has no empty center for the four diamond guide pieces.
                piece:SetPoint("TOPRIGHT", cluster.slots[spot], "TOPRIGHT", -1, -1)
            else
                piece:SetPoint("CENTER", cluster, "CENTER", dir[1] * offset, -dir[2] * offset)
            end
        end
    end
    if group.label then
        group.label:SetShown(group.row == "main" or strip)
        group.label:SetFont(textFont("xhbLabelFont", view.FONT_CAPS), g.size * view.LABEL_FONT * textScale("xhbLabelSize"),
            "")
        group.label:ClearAllPoints()
        if not strip then
            local labelY = g.modern and 0.27 or view.LABEL_Y
            group.label:SetPoint("CENTER", group, "TOPLEFT", width / 2, -g.size * labelY)
        end
    end
    group.helpFrame:SetSize(width, height)
    group.helpFrame:ClearAllPoints()
    group.helpFrame:SetPoint("CENTER", group, "CENTER", 0, 0)
    for _, line in ipairs(group.help) do
        line.text:SetFont(themedFont(view.FONT_HELP), g.size * view.HELP_FONT, "")
    end
end

local function clusterCenter(group, spot, scale)
    local center = group.centers[spot]
    -- In Xross, setSpots places a single face diamond at the outer edge,
    -- exactly where the outer diamond was with both clusters visible.
    if not group.strip then return center end
    -- Grow the entire line around its center, including its backdrop. In
    -- face-only mode the single remaining cluster occupies the center.
    local middle = group.stripCenter
    return group.spot[1] and middle + (center - middle) * scale or middle
end

local function placeGroup(group, g)
    local scale = group.grow
    for index, cluster in ipairs(group.clusters) do
        local spot = group.spot[index]
        cluster:SetShown(spot ~= nil)
        if spot then
            cluster:SetScale(scale)
            cluster:ClearAllPoints()
            local center = clusterCenter(group, spot, scale)
            cluster:SetPoint("CENTER", group, "TOPLEFT", center / scale, -group.height / 2 / scale)
        end
    end
end

local function layoutCover(pieces, group, g, first, last)
    local grow = g.grown
    local unit = group.strip and g.stripSize or g.size
    local pad = unit * view.PLATE_PAD * grow
    local half = (group.strip and g.stripWidth or g.diamondW) * grow / 2
    local left, right = nil, nil
    for index = first, last do
        local spot = group.spot[index]
        if spot then
            local x = clusterCenter(group, spot, grow)
            left = math.min(left or x - half, x - half)
            right = math.max(right or x + half, x + half)
        end
    end
    local height = group.height * grow
    pieces.edge = unit * view.PLATE_EDGE * grow
    layoutNine(pieces, group, left - pad, (group.height - height) / 2 - pad, right - left + pad * 2, height + pad * 2)
end

local function layoutPlate(group, g)
    if group.split then
        layoutCover(group.plate, group, g, 1, 1)
        layoutCover(group.plate2, group, g, 2, 2)
        return
    end
    layoutCover(group.plate, group, g, 1, 2)
end

local function levelGroup(group, base)
    if group.levelBase == base then
        return
    end
    group.levelBase = base
    group:SetFrameLevel(base)
    for _, cluster in ipairs(group.clusters) do
        cluster:SetFrameLevel(base)
        cluster.guideFrame:SetFrameLevel(base + 6)
    end
    for _, slot in pairs(group.slots) do
        slot:SetFrameLevel(base + 1)
        slot.recast:SetFrameLevel(base + 2)
        slot.cooldown:SetFrameLevel(base + 3)
        slot.top:SetFrameLevel(base + 4)
    end
    group.helpFrame:SetFrameLevel(base + 6)
end

local function makeMarks(board)
    local main = board.main
    board.divider = art(main, "ARTWORK", view.CROSS, view.CROSS.divider)
    board.stem = main:CreateTexture(nil, "ARTWORK")
    board.lock = art(main, "OVERLAY", view.CROSS, view.CROSS.locked)
    board.setText = caps(main, S(view.SET_FONT))
    board.setText:SetText("SET")
    board.setNumber = caps(main, S(view.SET_NUMBER_FONT))
    board.box = three(main, "ARTWORK", view.CROSS, view.CROSS.box, view.CROSS.boxCap)
    board.boxText = caps(main, S(view.BOX_FONT))
end

-- The vertical axis moves the camera. Calling that input R3 would suggest
-- clicking the stick instead of moving it.
local shortcutIconSize = 18
local shortcuts = {
    { face = 3, action = "Bags" },
    { face = 2, action = "Quest map" },
}

local function buildShortcuts(root)
    local panel = CreateFrame("Frame", nil, root)
    panel:SetFrameLevel(root:GetFrameLevel() + 60)
    panel.pill = three(panel, "BACKGROUND", view.CROSS, view.CROSS.pill, view.CROSS.pillCap)
    panel.keys, panel.actions, panel.rules = {}, {}, {}
    for i, item in ipairs(shortcuts) do
        panel.keys[i] = art(panel, "ARTWORK", view.CROSS, view.CROSS.face.Letters[item.face])
        panel.keys[i]:SetSize(shortcutIconSize, shortcutIconSize)
        panel.actions[i] = caps(panel, 13)
        panel.actions[i]:SetText(item.action)
        if i > 1 then
            local rule = panel:CreateTexture(nil, "ARTWORK")
            rule:SetSize(1, 14)
            panel.rules[i] = rule
        end
    end
    panel:Hide()
    view.shortcuts = panel
end

-- Shrink the artwork without scaling the anchor offsets in the editor.
local function pickSize(units)
    return S(units) * 0.8
end

local function buildPick(root)
    local pick = CreateFrame("Frame", nil, root)
    pick:SetSize(pickSize(5.6), pickSize(2.6))
    pick:SetFrameLevel(root:GetFrameLevel() + 60)
    pick.current = art(pick, "BACKGROUND", view.CROSS, view.CROSS.current)
    pick.current:SetSize(pickSize(0.66), pickSize(0.66))
    pick.current:SetBlendMode("ADD")
    pick.pieces = {}
    pick.numbers = {}
    for index = 1, 8 do
        local piece = art(pick, "ARTWORK", view.CROSS, view.CROSS.dpad[1])
        piece:SetSize(pickSize(view.PICK_PIECE), pickSize(view.PICK_PIECE))
        piece:SetPoint("CENTER", pick, "CENTER", pickSize(view.PICK_PIECES[index][1]), -pickSize(view.PICK_PIECES[index][2]))
        pick.pieces[index] = piece
        local number = pick:CreateFontString(nil, "OVERLAY")
        number:SetFont(themedFont(view.FONT_CAPS), pickSize(view.PICK_NUMBER), "")
        number:SetShadowColor(0, 0, 0, 0.9)
        number:SetShadowOffset(1, -1)
        number:SetPoint("CENTER", pick, "CENTER", pickSize(view.PICK_SPOTS[index][1]), -pickSize(view.PICK_SPOTS[index][2]))
        number:SetText(crossbar.PICK[index])
        pick.numbers[index] = number
    end
    pick.label = caps(pick, pickSize(view.PICK_LABEL))
    pick.label:SetPoint("CENTER", pick, "CENTER", 0, -pickSize(1.18))
    pick.label:SetText("CHANGE SET")
    pick:Hide()
    view.pick = pick
end

function view.build()
    if view.root then
        return view.root
    end
    fontRecasts()
    local root = CreateFrame("Frame", "AstraPadCrossbarView", UIParent)
    root:SetFrameStrata("MEDIUM")
    view.root = root
    -- If the entire game UI was hidden, events may have skipped every
    -- slot. A normal trigger transition also refreshes synchronously.
    root:SetScript("OnShow", function() view.queue() end)
    local main = CreateFrame("Frame", nil, root)
    main:SetAllPoints()
    view.main = main
    view.tops = {
        L = CreateFrame("Frame", "AstraPadWXHBLeft", root),
        R = CreateFrame("Frame", "AstraPadWXHBRight", root),
    }
    xiv.Layout.add("xhb", root)
    xiv.Layout.add("xhbWXL", view.tops.L)
    xiv.Layout.add("xhbWXR", view.tops.R)
    makeGroup(view, "mainL", "main", "L", main)
    makeGroup(view, "mainR", "main", "R", main)
    makeGroup(view, "topL", "top", "L", view.tops.L)
    makeGroup(view, "topR", "top", "R", view.tops.R)
    makeGroup(view, "both", "both", "B", main)
    makeMarks(view)
    buildPick(main)
    buildShortcuts(main)
    view.layout()
    view.driver = CreateFrame("Frame", nil, root)
    view.driver:SetScript("OnUpdate", view.update)
    view.driver:Hide()
    for index = 1, crossbar.SLOTS do
        local press = rawget(_G, "AstraPadPress" .. index)
        if press then
            press:HookScript("OnClick", function(_, _, down)
                if down then
                    view.flash(index)
                end
            end)
        end
    end
    local masque = not modern() and xiv.setting("xhbMasque") and LibStub and LibStub("Masque", true)
    if masque then
        local ok, group = pcall(masque.Group, masque, "AstraPad", "Cross Hotbar")
        if ok and group then
            view.masqued = true
            for _, slot in ipairs(view.slots) do
                slot.icon:RemoveMaskTexture(slot.mask)
                pcall(group.AddButton, group, slot, {
                    Icon = slot.icon,
                    Cooldown = slot.cooldown,
                    Normal = slot.frame,
                    Count = slot.count,
                    Highlight = slot.highlight,
                }, "Action")
            end
        end
    end
    return root
end

local function layoutGroups(board, g)
    for key, group in pairs(board.groups) do
        layoutGroup(group, g)
        group:ClearAllPoints()
        if group.row == "top" then
            group:SetPoint("CENTER", group:GetParent(), "CENTER", 0, 0)
        else
            group:SetPoint("CENTER", board.main, "TOPLEFT", g[key][1], -g[key][2])
        end
        placeGroup(group, g)
    end
end

local function layoutMarks(board, g)
    local lineTop = g.mainTop + g.size * view.LINE_TOP
    local lineBottom = g.mainTop + g.size * view.LINE_BOTTOM
    board.divider:SetSize(g.size * view.LINE_WIDTH, lineBottom - lineTop)
    board.divider:ClearAllPoints()
    board.divider:SetPoint("TOP", board.main, "TOPLEFT", g.middle, -lineTop)
    board.stem:SetSize(math.max(1, g.size * 0.04), lineBottom - lineTop)
    board.stem:ClearAllPoints()
    board.stem:SetPoint("CENTER", board.divider, "CENTER", 0, 0)
    board.stem:SetShown(g.modern)
    board.lock:SetSize(g.size * view.LOCK_W, g.size * view.LOCK_H)
    board.lock:ClearAllPoints()
    board.lock:SetPoint("CENTER", board.main, "TOPLEFT", g.middle, -(g.mainTop + g.size * view.LOCK_Y))
    local font, size = textFont("xhbLabelFont", view.FONT_CAPS), g.size * textScale("xhbLabelSize")
    board.setText:SetFont(font, size * view.SET_FONT, "")
    board.setNumber:SetFont(font, size * view.SET_NUMBER_FONT, "")
    board.boxText:SetFont(font, size * view.BOX_FONT, "")
    if g.modern then
        board.setNumber:SetTextColor(xiv.Theme.accent())
        xiv.Theme.solid(board.stem, xiv.Theme.accent())
    else
        board.setNumber:SetTextColor(unpack(view.LABEL_COLOR))
    end
    board.divider:SetShown(not g.modern)
end

function view.layout()
    local g = view.measure()
    if view.geo and view.geo.key == g.key then
        view.geo = g
        return false
    end
    view.geo = g
    view.root:SetSize(g.mainW, g.height)
    view.tops.L:SetSize(g.topWidth, g.topHeight)
    view.tops.R:SetSize(g.topWidth, g.topHeight)
    layoutGroups(view, g)
    layoutMarks(view, g)
    return true
end

local function lit(mode)
    if mode == "L" then
        return "mainL"
    end
    if mode == "R" then
        return "mainR"
    end
    if mode == "WXL" then
        return "topL"
    end
    if mode == "WXR" then
        return "topR"
    end
    if mode == "LR" or mode == "RL" then
        return "both"
    end
    return nil
end

function view.slotForPress(index, mode)
    local key = lit(mode or crossbar.state().mode)
    local group = key and view.groups[key]
    return group and group.slots[index]
end

function view.flash(index)
    local slot = view.slotForPress(index)
    if not slot or not slot:IsVisible() then
        return
    end
    fade(slot.flat and slot.skin.flash or slot.flash, 0.85, view.FLASH_TIME)
end

function view.update()
    local now = GetTime()
    local busy = false
    local finished
    for name, anim in pairs(view.anims) do
        local t = 1
        if anim.duration > 0 then
            t = math.min(1, math.max(0, (now - anim.start) / anim.duration))
        end
        local eased = 1 - (1 - t) * (1 - t)
        anim.apply(anim.from + (anim.to - anim.from) * eased)
        if t >= 1 then
            finished = finished or {}
            finished[#finished + 1] = name
        else
            busy = true
        end
    end
    if finished then
        for _, name in ipairs(finished) do
            local anim = view.anims[name]
            view.anims[name] = nil
            if anim and anim.done then
                anim.done()
            end
        end
    end
    for texture in pairs(view.fades) do
        local t = (now - texture.fadeStart) / texture.fadeTime
        if t >= 1 then
            texture:Hide()
            view.fades[texture] = nil
        else
            texture:SetAlpha(texture.fadePeak * (1 - t))
            busy = true
        end
    end
    if next(animatedProcs) and now - view.antsClock >= 1 / view.ANTS_RATE then
        view.antsClock = now
        view.antsFrame = (view.antsFrame + 1) % view.FRAME.ants.frames
        for slot in pairs(animatedProcs) do
            -- The main bar can finish fading out after the last refresh.
            if slot:IsVisible() then setAnts(slot, view.antsFrame)
            else setProc(slot, false) end
        end
    end
    if not busy and not next(animatedProcs) then
        view.driver:Hide()
    end
end

local function setPlate(group, on)
    local target = on and 1 or 0
    if group.plateTarget == target then
        return
    end
    group.plateTarget = target
    if not on then
        view.anims["plate" .. group.key] = nil
        group.plateAlpha = 0
        alphaNine(group.plate, 0)
        alphaNine(group.plate2, 0)
        return
    end
    animate("plate" .. group.key, group.plateAlpha, target, view.PLATE_TIME, function(value)
        group.plateAlpha = value
        alphaNine(group.plate, value)
        alphaNine(group.plate2, group.split and value or 0)
    end)
end

local function setGrow(group, target, snap)
    if group.growTarget == target then
        placeGroup(group, view.geo)
        return
    end
    group.growTarget = target
    if snap then
        view.anims["grow" .. group.key] = nil
        group.grow = target
        placeGroup(group, view.geo)
        return
    end
    animate("grow" .. group.key, group.grow, target, view.GROW_TIME, function(value)
        group.grow = value
        placeGroup(group, view.geo)
    end)
end

local function setSpots(group, four)
    if group.row == "top" and four then
        group.spot = { nil, group.side == "L" and 1 or 2 }
    else
        group.spot = { 1, 2 }
    end
end

local function placeTops(g, separate)
    for side, holder in pairs(view.tops) do
        local prefix = side == "L" and "xhbWXL" or "xhbWXR"
        local group = side == "L" and view.groups.topL or view.groups.topR
        if separate then
            if holder:GetParent() ~= UIParent then
                holder:SetParent(UIParent)
                holder:SetFrameStrata("MEDIUM")
                group.levelBase = nil
            end
            xiv.Layout.place(holder, prefix)
            holder:SetAlpha(1 - clamped(prefix .. "Alpha", 0, 100) / 100)
        else
            if holder:GetParent() ~= view.root then
                holder:SetParent(view.root)
                group.levelBase = nil
            end
            local center = side == "L" and g.topL or g.topR
            holder:SetScale(1)
            holder:SetAlpha(1)
            holder:ClearAllPoints()
            holder:SetPoint("CENTER", view.root, "TOPLEFT", center[1], -center[2])
        end
        holder:Show()
    end
end

local function rangeUnit()
    local nav = xiv.PartyNav
    return nav and nav.rangeUnit and nav.rangeUnit()
end

function view.updateTints()
    if not view.root or not view.root:IsShown() then
        return
    end
    local unit = rangeUnit()
    for _, slot in ipairs(view.slots) do
        if slot:IsVisible() then
            setTint(slot, unit)
        end
    end
end

local function refreshSlot(slot, action, numbers, names, center, sweep, unit)
    local filled = crossbar.hasAction(action)
    slot.action = action
    slot.filled = filled
    local name = names and filled and actionName(action) or nil
    if not names or name or slot.nameAction ~= action or not filled then
        slot.name = name
        slot.nameAction = action
    end
    placeCountdown(slot, center)
    local icon = filled and texture(action) or nil
    slot.icon:SetTexture(icon)
    slot.icon:SetShown(icon ~= nil)
    slot.empty:SetShown(not slot.flat and not filled)
    slot.frame:SetShown(not slot.flat and filled)
    slot.cooldown:SetHideCountdownNumbers(not numbers)
    if not view.masqued and slot.recastStyle ~= sweep then
        styleRecast(slot, sweep)
    end
    slot.rangeHelpful = nil
    local spell
    if filled then
        spell, slot.rangeKind, slot.rangeID = actionSpell(action)
        setCooldown(slot.cooldown, action, sweep and slot.recast or nil)
        setCount(slot, action)
    else
        slot.rangeKind, slot.rangeID = nil, nil
        slot.cooldown:Clear()
        slot.recast:Clear()
        slot.count:SetText("")
    end
    local current = filled and isCurrent(action)
    local proc = filled and overlayed(spell)
    if slot.flat then
        squareEdge(slot, current, proc)
    else
        slot.current:SetShown(current)
        setProc(slot, proc)
    end
    setTint(slot, unit)
end

local pending
function view.refreshSlots()
    -- A synchronous mode or layout change supersedes any queued refresh.
    pending = nil
    if not view.root or not view.root:IsShown() then return end
    local numbers = xiv.setting("xhbCooldownText") and true or false
    local names = xiv.setting("xhbHelp")
    local center = xiv.setting("xhbRecastPos") == "center"
    local sweep = xiv.setting("xhbRecastStyle") == "ffxiv" and not view.masqued and not modern()
    local map, base = crossbar.slotMap(), crossbar.baseSet()
    local unit = rangeUnit()
    -- All slots in a group share one route. Resolve it only after the
    -- current trigger state has revealed the appropriate groups/clusters.
    for _, group in pairs(view.groups) do
        if group:IsVisible() then
            local actions = groupActions(group, map, base)
            for index, slot in ipairs(group.slots) do
                if slot:IsVisible() then
                    refreshSlot(slot, actions and actions[index], numbers, names, center, sweep, unit)
                end
            end
        end
    end
    for slot in pairs(animatedProcs) do
        if not slot:IsVisible() then setProc(slot, false) end
    end
end

local function flush()
    view.queued = false
    local work = pending
    pending = nil
    if work then work() end
end

local tintEvents = {
    UNIT_POWER_UPDATE = true, ACTIONBAR_UPDATE_USABLE = true,
    ACTION_USABLE_CHANGED = true, SPELL_UPDATE_USABLE = true,
}

function view.queue(event)
    if not view.root or not view.root:IsShown() then return end
    -- A cooldown, slot, or proc event wins over a tint-only update, in
    -- either order. The same timer drains both kinds of work.
    if tintEvents[event] then pending = pending or view.updateTints
    else pending = view.refreshSlots end
    if view.queued then return end
    view.queued = true
    C_Timer.After(0, flush)
end

local function startTicker()
    if view.ticker or type(C_Timer.NewTicker) ~= "function" then
        return
    end
    view.ticker = C_Timer.NewTicker(view.RANGE_SECONDS, view.updateTints)
end

local function stopTicker()
    if view.ticker then
        view.ticker:Cancel()
        view.ticker = nil
    end
end

local function setHelp(group, g, on, guide)
    local frame = group.helpFrame
    local low, high = math.huge, -math.huge
    -- Names clear the upper row and the editor in both layouts. The help
    -- frame itself is scaled by the active-side growth factor.
    local rise = group.row == "top" and 0 or g.mainTop
    local edit = xiv.CrossbarEdit
    if edit and edit.active then
        rise = rise + (edit.WINDOW_H + edit.WINDOW_RISE) * g.size / (g.grown * group.baseScale)
    end
    for index, line in ipairs(group.help) do
        local slot = group.slots[index]
        local spot = group.spot[index <= 4 and 1 or 2]
        local name = on and spot and slot.filled and slot.name or nil
        line.text:SetText(name or "")
        line.text:SetShown(name ~= nil)
        showThree(line.pill, name ~= nil and not g.modern)
        if name and g.modern then
            if not line.bg then
                line.bg = frame:CreateTexture(nil, "BACKGROUND")
                surround(line.bg, line.text, 5, 2)
            end
            if g.skinKey == "ellesmere" then
                xiv.Theme.solid(line.bg, 0.025, 0.04, 0.065, 0.9)
            else
                xiv.Theme.solid(line.bg, xiv.Theme.background())
            end
        end
        if line.bg then line.bg:SetShown(name ~= nil and g.modern) end
        if name then
            local corner = (index - 1) % 4 + 1
            local outward = spot == 1 and -g.diamondW / 2 or g.diamondW / 2
            local center = group.centers[spot] + outward
            if not group.spot[1] then center = group.strip and group.stripCenter or group.centers[spot] end
            local x = center + view.HELP_SPREAD[corner] * group.width
            local y = view.HELP_ROWS[corner] * g.size + rise
            local width = line.text:GetStringWidth() + g.size * view.HELP_PILL_PAD * 2
            local height = g.size * view.HELP_PILL_H
            local left = x - width / 2
            line.text:ClearAllPoints()
            line.text:SetPoint("CENTER", frame, "TOPLEFT", x, y)
            layoutThree(line.pill, frame, left, -y - height / 2, width, height)
            low = math.min(low, left)
            high = math.max(high, left + width)
        end
    end
    frame:SetShown(on)
    local faces = view.CROSS.face[xiv.Pad.style()] or view.CROSS.face.Letters
    for index, cluster in ipairs(group.clusters) do
        for spot, piece in ipairs(cluster.guide) do
            coords(piece, view.CROSS, index == 1 and view.CROSS.dpad[spot] or faces[spot])
        end
        cluster.guideFrame:SetShown(guide and not g.modern)
    end
    return low, high
end

local function setMain(shown)
    local target = shown and 1 or 0
    if view.mainTarget == target then
        return
    end
    view.mainTarget = target
    view.main:Show()
    animate("main", view.main:GetAlpha(), target, view.FADE_TIME, function(value)
        view.main:SetAlpha(value)
    end, function()
        if view.mainTarget == 0 then
            view.main:Hide()
        end
    end)
end

local function dressGroup(group, g, four, level)
    setSpots(group, four)
    group.helpFrame:SetScale(g.grown)
    levelGroup(group, level)
    if not g.modern then layoutPlate(group, g) end
    if group.label then
        local trigger = group.side == "L" and xiv.Pad.LEFT_TRIGGER or xiv.Pad.RIGHT_TRIGGER
        local double = group.row == "top"
        group.label:SetText((double and "2x " or "") .. xiv.Pad.keyName(trigger))
        if double and group.strip then
            group.label:ClearAllPoints()
            if group.side == "L" then
                group.label:SetPoint("RIGHT", group.clusters[four and 2 or 1], "LEFT", -g.size * 0.4, 0)
            else
                group.label:SetPoint("LEFT", group.clusters[2], "RIGHT", g.size * 0.4, 0)
            end
        end
        badge(group.label, g.modern and group.strip, group.lit)
        if g.modern and not group.strip and group.lit then group.label:SetTextColor(xiv.Theme.accent()) end
    end
end

local function drawLabel(board, g, word, number)
    local y = g.mainTop + g.diamondH + g.size * view.SET_Y
    local gap = g.size * view.SET_GAP
    board.setText:SetText(word)
    board.setNumber:SetText(number)
    local locked = view.locked()
    coords(board.lock, view.CROSS, locked and view.CROSS.locked or view.CROSS.unlocked)
    local changeable = xiv.setting("xhbSetChange") and true or false
    showThree(board.box, changeable and not g.modern)
    board.boxText:SetShown(changeable)
    board.boxText:SetText(xiv.Pad.keyName(xiv.Pad.SET_KEY))
    badge(board.boxText, changeable and g.modern, false)
    board.lock:SetShown(not g.modern or locked)
    board.setNumber:ClearAllPoints()
    board.setText:ClearAllPoints()
    board.setNumber:SetPoint("RIGHT", board.main, "TOPLEFT", g.middle - gap, -y)
    board.setText:SetPoint("BOTTOMRIGHT", board.setNumber, "BOTTOMLEFT", -g.size * 0.08, 0)
    if g.modern then
        board.boxText:ClearAllPoints()
        board.boxText:SetPoint("LEFT", board.main, "TOPLEFT", g.middle + gap + 7, -y)
        return
    end
    if not changeable then
        return
    end
    local inset = view.CROSS.boxInset
    local source = view.CROSS.box
    local scale = g.size * view.BOX_STROKE / (source[4] - source[3] - inset[3] - inset[4])
    local stroke = math.max(g.size * view.BOX_MIN, board.boxText:GetStringWidth() + g.size * view.BOX_PAD * 2)
    local width = stroke + (inset[1] + inset[2]) * scale
    local height = (source[4] - source[3]) * scale
    local left = g.middle + gap - inset[1] * scale
    local top = y - height / 2 + (inset[3] - inset[4]) * scale / 2
    layoutThree(board.box, board.main, left, top, width, height)
    board.boxText:ClearAllPoints()
    board.boxText:SetPoint("CENTER", board.main, "TOPLEFT", g.middle + gap + stroke / 2, -y)
end

local function setLabel()
    local state = crossbar.state()
    local word, number = "SET", tostring(crossbar.baseSet())
    if state.mode == "LR" or state.mode == "RL" or
        (view.geo.modern and (state.mode == "WXL" or state.mode == "WXR")) then
        local set, side = crossbar.route(crossbar.routeTag(state.mode))
        word = set == "X" and "EXTRA" or "SET"
        number = tostring(set == "X" and side or set)
        if view.geo.modern and set ~= "X" then number = number .. side end
    end
    drawLabel(view, view.geo, word, number)
end

local function anchorShoulderPanel(panel, editing, padding)
    local geo = view.geo
    panel:ClearAllPoints()
    if editing then
        panel:SetPoint("CENTER", view.root, "TOPLEFT", geo.middle, -geo.mainY)
    else
        -- The root reserves the upper row even when it is hidden or detached.
        local y = 6 - geo.mainTop
        if (view.preview or xiv.setting("xhbShowTop")) and not xiv.setting("xhbWXSeparate") then
            local half = geo.line and (geo.stripWidth + (geo.stripGap + 3) / 2 + geo.size * 0.6) or geo.topWidth / 2
            local room = geo.middle - geo.topL[1] - half
            if room < panel:GetWidth() / 2 + padding and geo.topRise < panel:GetHeight() + 10 then
                y = 5
            end
        end
        panel:SetPoint("BOTTOM", view.root, "TOP", 0, y)
    end
end

local function showShortcuts(style, editing)
    local panel, geo = view.shortcuts, view.geo
    local r, g, b = 1, 0.87, 0.54
    if geo.modern then
        xiv.Theme.panel(panel, false)
        r, g, b = xiv.Theme.accent()
    end
    for _, texture in ipairs(panel.astraPanel or {}) do texture:SetShown(geo.modern) end
    showThree(panel.pill, not geo.modern)
    -- The guide lists the full chord. Keep just the two quick opens here.
    local faces = view.CROSS.face[style] or view.CROSS.face.Letters
    local font, w = themedFont(view.FONT_HELP), 0
    for i, item in ipairs(shortcuts) do
        local key, action = panel.keys[i], panel.actions[i]
        if i > 1 then
            local rule = panel.rules[i]
            rule:SetColorTexture(r, g, b, 0.35)
            rule:ClearAllPoints()
            rule:SetPoint("CENTER", panel, "LEFT", w, 0)
        end
        coords(key, view.CROSS, faces[item.face])
        action:SetFont(font, 13, "")
        key:ClearAllPoints()
        key:SetPoint("LEFT", panel, "LEFT", w + 10, 0)
        action:ClearAllPoints()
        action:SetPoint("LEFT", key, "RIGHT", 5, 0)
        w = w + shortcutIconSize + action:GetStringWidth() + 25
    end
    panel:SetSize(w, 28)
    if not geo.modern then layoutThree(panel.pill, panel, -10, -3, w + 20, 34) end
    anchorShoulderPanel(panel, editing, geo.modern and 5 or 15)
    panel:Show()
end

local function setPick(state)
    local pick = view.pick
    if state.mode ~= "PICK" then
        pick:Hide()
        view.shortcuts:Hide()
        return
    end
    local style = xiv.Pad.style()
    local flat = view.geo.modern
    local editing = xiv.CrossbarEdit and xiv.CrossbarEdit.active
    if state.layer then
        pick:Hide()
        return showShortcuts(style, editing)
    end
    view.shortcuts:Hide()
    pick.current:SetShown(not flat)
    pick.label:SetFont(themedFont(view.FONT_CAPS), pickSize(view.PICK_LABEL), "")
    local faces = view.CROSS.face[style] or view.CROSS.face.Letters
    for index = 1, 8 do
        local rect = index <= 4 and view.CROSS.dpad[index] or faces[index - 4]
        coords(pick.pieces[index], view.CROSS, rect)
    end
    local current = crossbar.baseSet()
    for index, number in ipairs(pick.numbers) do
        local on = crossbar.PICK[index] == current
        number:SetFont(themedFont(view.FONT_CAPS), pickSize(view.PICK_NUMBER), "")
        if on and flat then
            number:SetTextColor(xiv.Theme.accent())
        elseif on then
            pick.current:ClearAllPoints()
            pick.current:SetPoint("CENTER", number, "CENTER", 0, 0)
            number:SetTextColor(1, 1, 1)
        else
            number:SetTextColor(view.LABEL_COLOR[1], view.LABEL_COLOR[2], view.LABEL_COLOR[3])
        end
    end
    anchorShoulderPanel(pick, editing, 5)
    pick:Show()
end

local function transparency(key)
    return 1 - clamped(key, 0, 100) / 100
end

function view.refresh()
    if not crossbar.enabled then
        if xiv.ClassWheels then xiv.ClassWheels.refresh() end
        if view.root then
            view.root:Hide()
            view.tops.L:Hide()
            view.tops.R:Hide()
            view.mainTarget = nil
        end
        stopTicker()
        for slot in pairs(animatedProcs) do setProc(slot, false) end
        return
    end
    view.build()
    view.layout()
    local g = view.geo
    xiv.Layout.place(view.root, "xhb")
    view.root:SetAlpha(transparency("xhbAlpha"))
    view.root:Show()
    placeTops(g, xiv.setting("xhbWXSeparate") and true or false)
    local state = crossbar.state()
    local active = lit(state.mode)
    if active == "both" then
        view.bothMode = state.mode
    end
    local preview = view.preview and true or false
    local expanded = active == "both"
    local allTop = preview or (xiv.setting("xhbShowTop") and true or false)
    local four = not xiv.setting("xhbWX8")
    local visible = {
        mainL = not expanded,
        mainR = not expanded,
        both = expanded,
        topL = allTop or active == "topL",
        topR = allTop or active == "topR",
    }
    local idle = transparency("xhbFadeIdle")
    local using = transparency("xhbFadeActive")
    local other = transparency("xhbFadeInactive")
    local help = xiv.setting("xhbHelp") and true or false
    local guide = xiv.setting("xhbGuide") and true or false
    setMain(preview or xiv.setting("xhbAlways") or state.mode ~= "none")
    for key, group in pairs(view.groups) do
        group.lit = active == key
        dressGroup(group, g, four, active == key and view.LEVEL_ACTIVE or view.LEVEL_IDLE)
        group:SetShown(visible[key])
        setPlate(group, not g.modern and group.lit)
        local grow = 1
        local alpha = idle
        if active == key then
            grow = g.grown
            alpha = using
        elseif active then
            grow = g.shrunk
            alpha = other
        end
        setGrow(group, grow, active == nil)
        if g.modern then squareHints(group, guide) end
        for _, slot in ipairs(group.slots) do
            slot:SetAlpha(alpha)
        end
    end
    view.divider:SetShown(not g.modern and not expanded)
    view.stem:SetShown(g.modern and not expanded)
    setLabel()
    setPick(state)
    view.refreshSlots()
    for key, group in pairs(view.groups) do
        setHelp(group, g, help and active == key, guide and active == key)
    end
    if xiv.ClassWheels then xiv.ClassWheels.refresh() end
    startTicker()
end

function view.setPreview(on)
    on = on and true or false
    if view.preview == on then
        return
    end
    view.preview = on
    if crossbar.enabled then
        view.refresh()
    end
end

local function newBoard(parent)
    return { main = CreateFrame("Frame", nil, parent), groups = {}, slots = {} }
end

local function runRecast(slot, start)
    slot.cooldown:SetCooldown(start, slot.loop)
    if slot.recastStyle then
        slot.recast:SetCooldown(start, slot.loop)
    end
end

local function loopRecast(cooldown)
    runRecast(cooldown:GetParent(), GetTime())
end

local function newPanel(stage)
    fontRecasts()
    local root = CreateFrame("Frame", nil, stage)
    root:SetSize(1, 1)
    local panel = { root = root, held = newBoard(root), idle = newBoard(root), recasts = newBoard(root) }

    local held = panel.held
    held.tops = { L = CreateFrame("Frame", nil, held.main), R = CreateFrame("Frame", nil, held.main) }
    makeGroup(held, "mainL", "main", "L", held.main)
    makeGroup(held, "mainR", "main", "R", held.main)
    makeGroup(held, "topL", "top", "L", held.tops.L)
    makeGroup(held, "topR", "top", "R", held.tops.R)
    makeMarks(held)

    local idle = panel.idle
    makeGroup(idle, "mainL", "main", "L", idle.main)
    makeGroup(idle, "mainR", "main", "R", idle.main)
    makeMarks(idle)

    local recasts = panel.recasts
    makeGroup(recasts, "mainL", "main", "L", recasts.main)

    for _, board in ipairs({ held, idle, recasts }) do
        for key, group in pairs(board.groups) do
            for index, slot in ipairs(group.slots) do
                local spell = view.SAMPLE_SPELLS[view.SAMPLE_OFFSET[key] + index]
                slot.filled = true
                slot.name = C_Spell.GetSpellName(spell)
                slot.icon:SetTexture(C_Spell.GetSpellTexture(spell))
                slot.empty:Hide()
            end
        end
    end

    for index, recast in pairs(view.SAMPLE_RECASTS) do
        local slot = recasts.groups.mainL.slots[index]
        slot.loop = recast.time
        slot.cooldown:SetScript("OnCooldownDone", loopRecast)
    end
    return panel
end

local function snapGroup(group, g, plate, grow, alpha)
    if g.modern then
        group.lit = plate
        squareHints(group, xiv.setting("xhbGuide"))
        for _, slot in ipairs(group.slots) do squareEdge(slot, false, false) end
        plate = false
    end
    alphaNine(group.plate, plate and 1 or 0)
    alphaNine(group.plate2, plate and group.split and 1 or 0)
    group.grow = grow
    placeGroup(group, g)
    for _, slot in ipairs(group.slots) do
        slot:SetAlpha(alpha)
    end
end

local function placeBoard(board, root, g, x, y)
    board.main:SetSize(g.mainW, g.height)
    board.main:ClearAllPoints()
    board.main:SetPoint("TOPLEFT", root, "TOPLEFT", x, -y)
end

local function drawRecasts(panel, g)
    local board = panel.recasts
    local group = board.groups.mainL
    layoutGroups(board, g)
    dressGroup(group, g, false, panel.root:GetFrameLevel() + view.LEVEL_IDLE)
    snapGroup(group, g, false, 1, 1)

    local numbers = xiv.setting("xhbCooldownText") and true or false
    local center = xiv.setting("xhbRecastPos") == "center"
    local sweep = xiv.setting("xhbRecastStyle") == "ffxiv" and not view.masqued and not g.modern
    local now = GetTime()
    for index, slot in ipairs(group.slots) do
        slot.cooldown:SetHideCountdownNumbers(not numbers)
        placeCountdown(slot, center)
        if slot.recastStyle ~= sweep then
            styleRecast(slot, sweep)
        end
        local recast = view.SAMPLE_RECASTS[index]
        if recast then
            runRecast(slot, now - recast.spent)
        end
    end

    placeBoard(board, panel.root, g, 0, -g.mainTop)
    return g.sideW, g.diamondH
end

local function heldBox(g, tops, help, low, high)
    local pad = g.size * view.PLATE_PAD * g.grown
    local left = g.diamondW * (1 - g.grown) / 2 - pad
    local top = g.mainY - g.diamondH * g.grown / 2 - pad
    local right = g.mainW
    local bottom = math.max(g.height, g.mainY + g.diamondH * g.grown / 2 + pad)

    if tops then
        local inset = g.diamondW * g.topScale * (1 - g.shrunk) / 2
        left = math.min(left, g.topL[1] - g.topWidth / 2 + inset)
        right = math.max(right, g.topR[1] + g.topWidth / 2 - inset)
        top = math.min(top, g.topY - g.topHeight * g.shrunk / 2)
    end
    if help then
        local middle = g.sideW / 2
        local rise = (view.HELP_ROWS[1] + view.HELP_PILL_H / 2) * g.size
        rise = rise + g.mainTop
        left = math.min(left, middle + (low - middle) * g.grown)
        right = math.max(right, middle + (high - middle) * g.grown)
        top = math.min(top, g.mainY - (g.diamondH / 2 + rise) * g.grown)
    end

    return left, top, right, bottom
end

local function drawBar(panel, g, rest, tops)
    local root, held, idle = panel.root, panel.held, panel.idle
    local level = root:GetFrameLevel()
    local four = not xiv.setting("xhbWX8")
    local help = xiv.setting("xhbHelp") and true or false
    local guide = xiv.setting("xhbGuide") and true or false
    local using = transparency("xhbFadeActive")
    local other = transparency("xhbFadeInactive")

    layoutGroups(held, g)
    layoutMarks(held, g)
    drawLabel(held, g, "SET", "1")
    for side, holder in pairs(held.tops) do
        local center = side == "L" and g.topL or g.topR
        holder:SetSize(g.topWidth, g.topHeight)
        holder:ClearAllPoints()
        holder:SetPoint("CENTER", held.main, "TOPLEFT", center[1], -center[2])
        holder:SetShown(tops)
    end
    for key, group in pairs(held.groups) do
        local on = key == "mainL"
        dressGroup(group, g, four, level + (on and view.LEVEL_ACTIVE or view.LEVEL_IDLE))
        snapGroup(group, g, on, on and g.grown or g.shrunk, on and using or other)
    end
    local low, high = setHelp(held.groups.mainL, g, help, guide)
    local left, top, right, bottom = heldBox(g, tops, help, low, high)

    local y = 0
    if rest then
        layoutGroups(idle, g)
        layoutMarks(idle, g)
        drawLabel(idle, g, "SET", "1")
        local alpha = transparency("xhbFadeIdle")
        for _, group in pairs(idle.groups) do
            dressGroup(group, g, four, level + view.LEVEL_IDLE)
            snapGroup(group, g, false, 1, alpha)
        end
        placeBoard(idle, root, g, -left, -g.mainTop)
        y = g.height - g.mainTop + view.PANEL.gap
    end
    placeBoard(held, root, g, -left, y - top)
    return right - left, y + bottom - top
end

function view.sample(stage, state)
    if not xiv.setting("crossbar") then
        return nil
    end
    local panel = view.panel
    if not panel then
        panel = newPanel(stage)
        view.panel = panel
    end

    local g = view.measure()
    local recast = state == "recast"
    local rest = state == "fade" and xiv.setting("xhbAlways") and true or false
    panel.held.main:SetShown(not recast)
    panel.idle.main:SetShown(rest)
    panel.recasts.main:SetShown(recast)
    local width, height
    if recast then
        width, height = drawRecasts(panel, g)
    else
        width, height = drawBar(panel, g, rest, state == "wide" or xiv.setting("xhbShowTop") and true or false)
    end

    local P = view.PANEL
    local unit = UIParent:GetEffectiveScale() * xiv.Layout.scale("xhb") / stage:GetEffectiveScale()
    local room = math.min((stage:GetWidth() - 2 * P.pad) / (width * unit),
        (stage:GetHeight() - 2 * P.pad) / (height * unit))
    local zoom = room
    if room >= 1 then
        zoom = math.min(P.zoom, math.floor(room))
    end

    local root = panel.root
    root:SetSize(width, height)
    root:SetScale(zoom * unit)
    root:ClearAllPoints()
    root:SetPoint("CENTER", stage, "CENTER", 0, 0)
    return root, zoom
end

function view.styleText()
    fontRecasts()
    local boards = { view }
    if view.panel then
        boards = { view, view.panel.held, view.panel.idle, view.panel.recasts }
    end
    for _, board in ipairs(boards) do
        for _, slot in ipairs(board.slots) do
            fontCount(slot)
            slot.recastCenter = nil
            slot.edgeState = nil
        end
    end
    if not view.root then
        return
    end
    view.geo = nil
    view.refresh()
end

function view.restyle()
    view.styleText()
    if view.root and xiv.CrossbarEdit and xiv.CrossbarEdit.refresh then
        xiv.CrossbarEdit.refresh()
    end
end

crossbar.onChange(view.refresh)

for _, event in ipairs({
    "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_UPDATE_COOLDOWN", "ACTIONBAR_UPDATE_USABLE", "ACTIONBAR_UPDATE_STATE",
    "ACTION_USABLE_CHANGED", "SPELL_UPDATE_COOLDOWN", "SPELL_UPDATE_USABLE", "SPELL_UPDATE_CHARGES", "PLAYER_TARGET_CHANGED",
    "SPELLS_CHANGED", "BAG_UPDATE_DELAYED", "UPDATE_MACROS", "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW",
    "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", "START_AUTOREPEAT_SPELL", "STOP_AUTOREPEAT_SPELL", "PLAYER_ENTER_COMBAT",
    "PLAYER_LEAVE_COMBAT", "UPDATE_SHAPESHIFT_FORM", "PLAYER_ENTERING_WORLD",
}) do
    xiv.on(event, view.queue)
end

xiv.on("UNIT_POWER_UPDATE", function(event, unit)
    if unit == "player" then
        view.queue(event)
    end
end)

view.draw = { art = art, three = three, layoutThree = layoutThree, showThree = showThree,
    texture = texture, actionName = actionName, stockRing = stockRing }
