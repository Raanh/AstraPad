local _, xiv = ...

local targetBar = {}
xiv.TargetBar = targetBar

-- Party gauges, aura frames and timer styles.
-- No target/focus views, unit hooks, or frame replacement.
local function rgb(r, g, b)
    return { r / 255, g / 255, b / 255 }
end

targetBar.ATLAS = xiv.JobIcons.ATLAS
targetBar.STATUS_GLOSS = xiv.MEDIA .. "Textures\\StatusGloss"
targetBar.ATLAS_WIDTH = 256
targetBar.ATLAS_HEIGHT = 128
targetBar.STATUS_FRAME = { buff = { x = 0, y = 0, w = 96, h = 128 }, debuff = { x = 96, y = 0, w = 96, h = 128 } }
targetBar.STATUS_MASK = {
    buff = xiv.MEDIA .. "Textures\\StatusBuffMask",
    debuff = xiv.MEDIA .. "Textures\\StatusDebuffMask",
}
targetBar.CLEANSE = xiv.MEDIA .. "Textures\\StatusCleanse"
targetBar.CLEANSE_TYPES = { "Magic", "Curse", "Disease", "Poison" }
targetBar.WHITE = "Interface\\Buttons\\WHITE8X8"
targetBar.NAME_FONT = xiv.FONT_BODY
targetBar.TIMER_FONTS = xiv.TIMER_FONTS
targetBar.TIMER_SIZE = 10
targetBar.FIT_TIMER_SIZE = 9.5
targetBar.COUNT_SIZE = 11
targetBar.COUNT_LAYER = 3
targetBar.COUNT_SPOTS = { corner = { "TOPRIGHT", 1, 1 }, center = { "CENTER", 0, 0 }, bottom = { "BOTTOMRIGHT", 1, -1 } }
targetBar.COUNT_EDGES = {
    xiv = { shadow = 0.8 },
    shadow = { flags = "none", shadow = 1.6 },
    outline = { flags = "outline", shadow = 0.8 },
    thick = { flags = "thick", shadow = 0.8 },
}
targetBar.CAP_TOP = 0.15
targetBar.SLOT = { w = 23, h = 30.67, gap = 5, x = 2.3, y = 12, line = 7, timer = 25.9, max = 30 }
targetBar.ICON_BOX = { buff = { 1.92, 1.95, 21.08, 24.92 }, debuff = { 1.92, 5.75, 21.08, 28.72 } }
targetBar.ICON_CROP = xiv.ICON_CROP
targetBar.CLEANSE_BOX = { rise = 0.96, h = 5.75 }
targetBar.SCREEN_UNITS = 768
targetBar.ON_ICON = "icon"
targetBar.TIMER_COLOR = rgb(203, 254, 217)
targetBar.TIMER_EDGE = rgb(37, 97, 60)
targetBar.TIMER_LOOK = { size = targetBar.TIMER_SIZE, top = targetBar.SLOT.timer, x = 0, core = targetBar.TIMER_COLOR,
    edge = targetBar.TIMER_EDGE, shadow = 0.8, shadowAlpha = 1 }
targetBar.COUNT_COLOR = rgb(255, 255, 255)
targetBar.EXPIRING = 5
targetBar.PULSE_STEP = 0.25
targetBar.PULSE_DIM = 0.4
targetBar.EXPIRING_COLOR = rgb(255, 160, 60)
targetBar.statusSlots = {}
targetBar.curves = {}
targetBar.restylePending = false
targetBar.CAST_EVENTS = {
    UNIT_SPELLCAST_START = true, UNIT_SPELLCAST_STOP = true, UNIT_SPELLCAST_FAILED = true,
    UNIT_SPELLCAST_INTERRUPTED = true, UNIT_SPELLCAST_DELAYED = true, UNIT_SPELLCAST_CHANNEL_START = true,
    UNIT_SPELLCAST_CHANNEL_UPDATE = true, UNIT_SPELLCAST_CHANNEL_STOP = true,
    UNIT_SPELLCAST_INTERRUPTIBLE = true, UNIT_SPELLCAST_NOT_INTERRUPTIBLE = true,
}

local function crop(texture, piece)
    texture:SetTexture(targetBar.ATLAS)
    texture:SetTexCoord(piece.x / targetBar.ATLAS_WIDTH, (piece.x + piece.w) / targetBar.ATLAS_WIDTH,
        piece.y / targetBar.ATLAS_HEIGHT, (piece.y + piece.h) / targetBar.ATLAS_HEIGHT)
end

local function font(fs, path, size, role)
    xiv.Appearance.face(fs, path, size, role)
    fs:SetShadowOffset(0, 0)
    fs:SetWordWrap(false)
end

local function edges(frame, layer)
    local top = frame:CreateTexture(nil, layer)
    top:SetTexture(targetBar.WHITE)
    top:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, 0)
    top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, 0)
    top:SetHeight(1)
    local bottom = frame:CreateTexture(nil, layer)
    bottom:SetTexture(targetBar.WHITE)
    bottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 1, 0)
    bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 0)
    bottom:SetHeight(1)
    local left = frame:CreateTexture(nil, layer)
    left:SetTexture(targetBar.WHITE)
    left:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -1)
    left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 1)
    left:SetWidth(1)
    local right = frame:CreateTexture(nil, layer)
    right:SetTexture(targetBar.WHITE)
    right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -1)
    right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 1)
    right:SetWidth(1)
    return { top = top, bottom = bottom, left = left, right = right }
end

local function iconCoords(box)
    local w, h = box[3] - box[1], box[4] - box[2]
    local span = (1 - 2 * targetBar.ICON_CROP) / (1 + xiv.setting("statusZoom") / 100)
    local half = span * w / h / 2
    return { 0.5 - half, 0.5 + half, 0.5 - span / 2, 0.5 + span / 2 }
end

local function timerFormat()
    local formatter = C_StringUtil.CreateNumericRuleFormatter()
    formatter:AddBreakpoint({ threshold = 0, format = "%d", step = 1, rounding = 1 })
    formatter:AddBreakpoint({ threshold = 60, format = "%dm", components = { { div = 60, step = 1, rounding = 1 } } })
    formatter:AddBreakpoint({ threshold = 3600, format = "%dh", components = { { div = 3600, step = 1, rounding = 1 } } })
    return { textFormat = { formatString = "{}", components = { { property = 0, formatter = formatter } } } }
end


targetBar.timerFormat = timerFormat()

local function expiringCurve(look)
    local curve = targetBar.curves[look]
    if curve then
        return curve
    end
    curve = C_CurveUtil.CreateColorCurve()
    curve:SetType(Enum.LuaCurveType.Cosine)
    local warm = targetBar.EXPIRING_COLOR
    local steps = math.floor(targetBar.EXPIRING / targetBar.PULSE_STEP + 0.5)
    for i = 0, steps do
        local alpha = i % 2 == 1 and targetBar.PULSE_DIM or 1
        curve:AddPoint(i * targetBar.PULSE_STEP, CreateColor(warm[1], warm[2], warm[3], alpha))
    end
    local core = look.core
    curve:AddPoint(targetBar.EXPIRING + 0.01, CreateColor(core[1], core[2], core[3], 1))
    targetBar.curves[look] = curve
    return curve
end

local function timerOptions(look)
    if not xiv.setting("statusExpiring") then
        return targetBar.timerFormat
    end
    return { textFormat = targetBar.timerFormat.textFormat,
        textColor = { curve = expiringCurve(look), property = Enum.DurationTextBindingProperty.RemainingDuration } }
end

local function pixelsPer(frame)
    local _, height = GetPhysicalScreenSize()
    return frame:GetEffectiveScale() * height / targetBar.SCREEN_UNITS
end

local function snap(fit, units)
    return math.floor(units * fit.p + 0.5) / fit.p
end

local function fitAt(fit, p)
    local S, C = targetBar.SLOT, targetBar.CLEANSE_BOX
    fit.p = p
    fit.w, fit.h = snap(fit, S.w), snap(fit, S.h)
    fit.cleanse, fit.rise = snap(fit, C.h), snap(fit, C.rise)
    for kind, box in pairs(targetBar.ICON_BOX) do
        fit.boxes[kind] = { snap(fit, box[1]), snap(fit, box[2]), snap(fit, box[3]), snap(fit, box[4]) }
    end
    return fit
end

local function newFit()
    return fitAt({ boxes = {}, fitted = false }, 1)
end

local function fitTo(fit, frame)
    local p = pixelsPer(frame)
    if fit.fitted and p == fit.p then
        return false
    end
    fitAt(fit, p)
    fit.fitted = true
    return true
end

local function align(frame, side)
    local p = pixelsPer(frame)
    local edge = side == "RIGHT" and frame:GetRight() or frame:GetLeft()
    local top = frame:GetTop()
    if not top or not edge or p <= 0 then return end
    local point, relative, relativePoint, x, y = frame:GetPoint(1)
    frame:SetPoint(point, relative, relativePoint, x + (math.floor(edge * p + 0.5) - edge * p) / p,
        y + (math.floor(top * p + 0.5) - top * p) / p)
end

targetBar.snap = snap
targetBar.newFit = newFit
targetBar.fitTo = fitTo
targetBar.align = align
targetBar.fit = newFit()

local function timerFont()
    return targetBar.TIMER_FONTS[xiv.setting("statusDigits")] or xiv.FONT_NUMBER
end

local function placeStatus(record)
    local fit, slot, look = record.fit, record.slot, record.look
    slot:SetSize(fit.w, fit.h)

    local box = fit.boxes[record.kind]
    local icon = record.icon
    -- Keep the AuraContainer's icon, timer, application count and dispel
    -- texture bound. Only the presentation changes when switching styles.
    if record.masked then
        icon:RemoveMaskTexture(record.mask)
        record.masked = false
    end
    if targetBar.flat then
        local edge = 1 / fit.p
        box = { edge, edge, fit.w - edge, fit.w - edge }
        if not record.border then
            local border = slot:CreateTexture(nil, "BACKGROUND")
            border:SetPoint("TOPLEFT", slot, "TOPLEFT")
            if record.kind == "debuff" then
                xiv.Theme.solid(border, 0.94, 0.33, 0.26, 1)
            else
                xiv.Theme.solid(border, 0.02, 0.025, 0.035, 1)
            end
            record.border = border
        end
        record.border:SetSize(fit.w, fit.w)
    end
    record.frame:SetShown(not targetBar.flat)
    if record.border then record.border:SetShown(targetBar.flat) end
    icon:ClearAllPoints()
    icon:SetPoint("TOPLEFT", slot, "TOPLEFT", box[1], -box[2])
    icon:SetPoint("BOTTOMRIGHT", slot, "TOPLEFT", box[3], -box[4])
    local c = iconCoords(box)
    icon:SetTexCoord(c[1], c[2], c[3], c[4])
    if not targetBar.flat then
        icon:AddMaskTexture(record.mask)
        record.masked = true
    end

    if xiv.setting("statusTimerAt") == targetBar.ON_ICON then
        xiv.Appearance.place(record.timer, "CENTER", slot, "TOPLEFT", fit.w / 2 + look.x, -(box[2] + box[4]) / 2, 0)
    else
        local top = targetBar.flat and fit.w or look.top
        xiv.Appearance.place(record.timer, "TOP", slot, "TOPLEFT", fit.w / 2 + look.x, -top, targetBar.CAP_TOP)
    end

    local spot = targetBar.COUNT_SPOTS[xiv.setting("statusCountAt")]
    record.count:ClearAllPoints()
    record.count:SetPoint(spot[1], icon, spot[1], spot[2], spot[3])

    if record.cleanse then
        record.cleanse:SetSize(fit.w, fit.cleanse)
        record.cleanse:ClearAllPoints()
        record.cleanse:SetPoint("TOPLEFT", slot, "TOPLEFT", 0, fit.rise)
    end
end

local function styleStatus(record)
    local A = xiv.Appearance
    local timer, count = timerFont(), targetBar.NAME_FONT
    local shadow, alpha = record.look.shadow, record.look.shadowAlpha
    if targetBar.flat then
        timer, count = xiv.Theme.font(timer), xiv.Theme.font(count)
        shadow, alpha = 1, 1
    end
    A.face(record.timer, timer, record.look.size * xiv.setting("statusTimerSize") / 100, A.NUMBER, nil, true)
    if targetBar.flat then
        record.timer:SetShadowColor(0, 0, 0, alpha)
    else
        local c = record.look.edge
        record.timer:SetShadowColor(c[1], c[2], c[3], alpha)
    end
    record.timer:SetShadowOffset(shadow, -shadow)
    local edge = targetBar.COUNT_EDGES[xiv.setting("statusCountEdge")]
    A.face(record.count, count, targetBar.COUNT_SIZE * xiv.setting("statusCountSize") / 100, A.NUMBER, nil,
        true, edge.flags)
    record.count:SetShadowOffset(edge.shadow, -edge.shadow)
    record.timer:SetShown(xiv.setting("statusTimer"))
    local gloss = targetBar.flat and 0 or xiv.setting("statusGloss") / 100
    record.gloss:SetAlpha(math.min(gloss, 1))
    record.boost:SetAlpha(math.max(gloss - 1, 0))
end

local function newGloss(slot, piece)
    local gloss = slot:CreateTexture(nil, "OVERLAY", nil, 1)
    gloss:SetTexture(targetBar.STATUS_GLOSS)
    gloss:SetTexCoord(piece.x / targetBar.ATLAS_WIDTH, (piece.x + piece.w) / targetBar.ATLAS_WIDTH,
        piece.y / targetBar.ATLAS_HEIGHT, (piece.y + piece.h) / targetBar.ATLAS_HEIGHT)
    gloss:SetAllPoints(slot)
    return gloss
end

local function dressStatus(slot, kind, look, fit)
    look = look or targetBar.TIMER_LOOK
    fit = fit or targetBar.fit

    local icon = slot:CreateTexture(nil, "ARTWORK")
    local mask = slot:CreateMaskTexture()
    mask:SetTexture(targetBar.STATUS_MASK[kind], "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(slot)

    local piece = targetBar.STATUS_FRAME[kind]
    local frame = slot:CreateTexture(nil, "OVERLAY")
    crop(frame, piece)
    frame:SetAllPoints(slot)
    local gloss, boost = newGloss(slot, piece), newGloss(slot, piece)

    local timer = slot:CreateFontString(nil, "OVERLAY")
    font(timer, timerFont(), look.size, xiv.Appearance.NUMBER)
    local tc, te = look.core, look.edge
    timer:SetTextColor(tc[1], tc[2], tc[3])
    timer:SetShadowColor(te[1], te[2], te[3], look.shadowAlpha)
    timer:SetShadowOffset(look.shadow, -look.shadow)
    timer:SetJustifyH("CENTER")

    local count = slot:CreateFontString(nil, "OVERLAY")
    count:SetDrawLayer("OVERLAY", targetBar.COUNT_LAYER)
    font(count, targetBar.NAME_FONT, targetBar.COUNT_SIZE, xiv.Appearance.NUMBER)
    local cc = targetBar.COUNT_COLOR
    count:SetTextColor(cc[1], cc[2], cc[3])
    count:SetShadowColor(0, 0, 0, 1)

    local cleanse
    if kind == "debuff" then
        cleanse = slot:CreateTexture(nil, "OVERLAY", nil, 1)
        cleanse:SetTexture(targetBar.CLEANSE)
        cleanse:Hide()
    end

    local record = { slot = slot, kind = kind, look = look, fit = fit, icon = icon, timer = timer, count = count,
        cleanse = cleanse, gloss = gloss, boost = boost, mask = mask, frame = frame }
    placeStatus(record)
    styleStatus(record)
    targetBar.statusSlots[#targetBar.statusSlots + 1] = record
    return icon, timer, count, cleanse, record
end

targetBar.dressStatus = dressStatus
targetBar.edges = edges

local function cleanseOptions()
    local assets = {}
    for _, name in ipairs(targetBar.CLEANSE_TYPES) do
        assets[name] = { asset = targetBar.CLEANSE }
    end
    return { style = Enum.CustomAuraButtonDispelTypeTextureStyle.CustomAsset, showWhenHarmful = true,
        customDispelAssetMap = assets }
end

targetBar.cleanseOptions = cleanseOptions()

local function bindTimer(record)
    if xiv.setting("statusTimer") then
        record.slot:SetDurationText(record.timer, timerOptions(record.look))
        return
    end
    record.slot:ClearDurationText()
    record.timer:SetText("")
end

local function initStatus(slot, kind, look, fit)
    look = look or targetBar.TIMER_LOOK
    local icon, _, count, cleanse, record = dressStatus(slot, kind, look, fit)
    record.aura = true
    slot:SetIcon(icon)
    bindTimer(record)
    slot:SetApplicationCount(count)
    if cleanse then
        slot:AddDispelTypeTexture(cleanse, targetBar.cleanseOptions)
    end
end

function targetBar.restyleStatuses()
    if InCombatLockdown() then
        targetBar.restylePending = true
        return
    end
    targetBar.restylePending = false
    for _, record in ipairs(targetBar.statusSlots) do
        placeStatus(record)
        styleStatus(record)
        if record.aura then
            bindTimer(record)
        end
    end
end

targetBar.initStatus = initStatus

local function unitTip(self)
    local unit = self:GetAttribute("unit")
    if not unit then return end
    GameTooltip_SetDefaultAnchor(GameTooltip, self)
    GameTooltip:SetUnit(unit)
end

targetBar.unitTip = unitTip


xiv.on("PLAYER_REGEN_ENABLED", function()
    if targetBar.restylePending then
        targetBar.restyleStatuses()
    end
end)
xiv.Appearance.watch(targetBar.restyleStatuses)
