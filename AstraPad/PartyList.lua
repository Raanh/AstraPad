local _, xiv = ...

local partyList = {}
xiv.PartyList = partyList

local function rgb(r, g, b)
    return { r / 255, g / 255, b / 255 }
end


partyList.ATLAS = xiv.JobIcons.ATLAS
partyList.WHITE = "Interface\\Buttons\\WHITE8X8"

partyList.NAME_FONT = xiv.FONT_BODY
partyList.DIGIT_FONT = xiv.FONT_NUMBER
partyList.NAME_SIZE = 13.4
partyList.NUMBER_SIZE = 12.6
partyList.CAP = 0.36

partyList.ROWS = 5
partyList.ROW_SIZE = { w = 252, h = 40, pitch = 40 }
partyList.STATUS = { gap = 2, max = 5 }
partyList.TIMER = { size = xiv.TargetBar.FIT_TIMER_SIZE, top = 26.4, x = 0 }
partyList.SHADE = { { 1, 0.3 }, { 2, 0.15 } }
partyList.STATE_TIME = 4
partyList.STATE_STRIDE = 3
partyList.CAST_TIME = 2.5
partyList.POWER_SHARE = 0.75
partyList.PLUS = "plus"
partyList.UP = "up"
partyList.PERCENT = "percent"
partyList.MANA = 0
partyList.FOOT = 0.8

-- The entire container follows the secure group state so every row (including
-- our own) disappears on conversion to raid, even during lockdown.
partyList.PARTY_ONLY = "[@raid1,exists] hide; [@party1,exists] show; hide"
partyList.TEST_ONLY = "[group][combat] hide; show"
partyList.NAME_RINGS = { { key = "halo", r = 1.055, a = 0.07 }, { key = "edge", r = 0.502, a = 0.323 } }
partyList.CAST_RINGS = { { key = "edge", r = 0.8, a = 0.85 } }
partyList.TEXT = { core = rgb(227, 247, 255), halo = rgb(0, 0, 0), edge = rgb(73, 123, 146) }
partyList.DIM_TEXT = { core = rgb(150, 160, 170), halo = rgb(0, 0, 0), edge = rgb(30, 50, 80) }
partyList.CAST_TEXT = { core = rgb(255, 255, 255), edge = rgb(10, 14, 22) }
partyList.GAUGE = { shade = rgb(8, 36, 70), outline = rgb(120, 190, 240), track = rgb(10, 24, 44),
    fill = rgb(255, 255, 255), foot = rgb(196, 194, 214) }
partyList.DIM_GAUGE = { shade = rgb(8, 36, 70), outline = rgb(70, 100, 130), track = rgb(10, 24, 44),
    fill = rgb(150, 160, 170), foot = rgb(118, 122, 138) }
partyList.CAST_GAUGE = { shade = rgb(40, 20, 0), outline = rgb(236, 150, 40), track = rgb(44, 26, 8),
    fill = rgb(255, 250, 240), foot = rgb(214, 200, 180) }
partyList.SHIELD = rgb(255, 196, 20)
partyList.HEAL = { 120 / 255, 230 / 255, 150 / 255, 0.59 }
partyList.OWN_TIMER = rgb(209, 244, 239)
partyList.OTHER_TIMER = rgb(232, 240, 248)

partyList.READY = { ready = "UI-LFG-ReadyMark-Raid", notready = "UI-LFG-DeclineMark-Raid", waiting = "UI-LFG-PendingMark-Raid" }
partyList.SUMMON = { "RaidFrame-Icon-SummonPending", "RaidFrame-Icon-SummonAccepted", "RaidFrame-Icon-SummonDeclined" }
partyList.REZ = "RaidFrame-Icon-Rez"
partyList.LEADER_ATLAS = "UI-HUD-UnitFrame-Player-Group-LeaderIcon"
partyList.UNITS = { "player", "party1", "party2", "party3", "party4" }
partyList.HELPFUL = "HELPFUL|PLAYER"
partyList.HARMFUL = "HARMFUL"
partyList.DISPELLABLE = "HARMFUL|RAID_PLAYER_DISPELLABLE"

-- WoW Forever uses separate aura IDs for spell ranks. Ask the client
-- to match these before applying the icon limit, including in combat.
local hotIDs = {}
for _, id in ipairs({
    139, 6074, 6075, 6076, 6077, 6078, 10927, 10928, 10929, 25315, -- Renew
    774, 1058, 1430, 2090, 2091, 3627, 8910, 9839, 9840, 9841, 25299, -- Rejuvenation
    8936, 8938, 8939, 8940, 8941, 9750, 9856, 9857, 9858, -- Regrowth
    408120, 1238214, 1238215, -- Wild Growth
    408124, -- Lifebloom
    408521, 1239242, 1239243, -- Riptide
}) do hotIDs[id] = true end
for id = 425268, 425277 do hotIDs[id] = true end -- alternate Renew ranks

partyList.HEALTH_EVENTS = { "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_ABSORB_AMOUNT_CHANGED", "UNIT_HEAL_PREDICTION" }
partyList.POWER_EVENTS = { "UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" }
partyList.STATE_EVENTS = { "UNIT_CONNECTION", "UNIT_FLAGS" }
partyList.OTHER_EVENTS = { "UNIT_NAME_UPDATE", "UNIT_LEVEL", "UNIT_IN_RANGE_UPDATE" }

partyList.SAMPLES = {
    { name = "Grimtusk", class = "WARRIOR", role = "TANK", health = 4870, power = 100, mana = false, cast = "Slam",
        debuff = "Interface\\Icons\\Spell_Shadow_CreepingPlague" },
    { name = "Stormhoof", class = "SHAMAN", role = "HEALER", health = 2950, power = 3410, mana = true, cast = "Healing Wave",
        debuff = "Interface\\Icons\\Spell_Nature_CorrosiveBreath" },
    { name = "Frostbyte", class = "MAGE", role = "DAMAGER", health = 2980, power = 3120, mana = true, cast = "Frostbolt",
        debuff = "Interface\\Icons\\Spell_Frost_FrostNova" },
    { name = "Arrowroot", class = "HUNTER", role = "DAMAGER", health = 3105, power = 3800, mana = true, cast = "Aimed Shot",
        debuff = "Interface\\Icons\\Spell_Shadow_CurseOfSargeras" },
}
partyList.SAMPLE_BUFFS = {
    { icon = "Interface\\Icons\\Spell_Holy_Renew", timer = "12", hot = true },
    { icon = "Interface\\Icons\\Spell_Holy_WordFortitude", timer = "28m" },
    { icon = "Interface\\Icons\\Spell_Nature_Regeneration", timer = "19m", other = true },
}
partyList.STATES = {
    {},
    { health = 0.8, shield = 0.35 },
    { health = 0.18, heal = 0.2, harmful = true },
    { health = 0, dead = true },
    { offline = true },
    { far = true },
    { casting = true },
    { dispel = true },
    { leader = true },
    { ready = "ready" },
    { summon = 1 },
    { health = 0, dead = true, rez = true },
}

partyList.rows = {}
partyList.painted = {}
partyList.looks = {}
partyList.live = false
partyList.refreshPending = false
partyList.testing = false
partyList.testPending = false
partyList.layoutPending = false
partyList.fit = xiv.TargetBar.newFit()
partyList.grid = xiv.TargetBar.newFit()
partyList.started = 0
partyList.phase = nil

local G = xiv.GlowText

local function place(region, point, row, x, y)
    region:ClearAllPoints()
    region:SetPoint(point, row, "TOPLEFT", x, -y)
end

-- The glow is drawn with offset copies. Give all of them the same clipping
-- width as the foreground, including when a long name gains a realm suffix.
local function constrain(text, width, align)
    text.fs:SetWidth(width)
    text.fs:SetJustifyH(align)
    for _, ring in ipairs(text.rings) do
        for _, copy in ipairs(ring.copies) do
            copy:SetWidth(width)
            copy:SetJustifyH(align)
        end
    end
end

local function setNumber(text, value)
    G.format(text, "%d", value)
end

local function setPercent(text, value)
    G.format(text, "%d%%", value)
end

local function newBar(owner, texture)
    local bar = CreateFrame("StatusBar", nil, owner)
    bar:SetStatusBarTexture(texture or partyList.WHITE)
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(0)
    return bar
end

local function newGauge(owner)
    local frame = CreateFrame("Frame", nil, owner)

    local shades = {}
    for i, step in ipairs(partyList.SHADE) do
        local shade = frame:CreateTexture(nil, "BACKGROUND", nil, -i)
        shade:SetTexture(partyList.WHITE)
        shade:SetPoint("TOPLEFT", frame, "TOPLEFT", -step[1], step[1])
        shade:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", step[1], -step[1])
        shades[i] = shade
    end

    local track = frame:CreateTexture(nil, "BORDER")
    track:SetTexture(partyList.WHITE)
    track:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    track:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)

    local fill = newBar(frame)
    fill:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
    local foot = newBar(frame)
    foot:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 1, 1)
    foot:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
    foot:SetHeight(1.2)
    foot:SetFrameLevel(fill:GetFrameLevel() + 1)

    return { frame = frame, shades = shades, track = track, fill = fill, foot = foot,
        edges = xiv.TargetBar.edges(frame, "ARTWORK"), inset = 1 }
end

local function addShields(gauge)
    local fillEnd = gauge.fill:GetStatusBarTexture()

    local clip = CreateFrame("Frame", nil, gauge.frame)
    clip:SetPoint("TOPLEFT", gauge.frame, "TOPLEFT", 1, -1)
    clip:SetPoint("BOTTOMRIGHT", gauge.frame, "BOTTOMRIGHT", -1, 1)
    clip:SetClipsChildren(true)
    clip:SetFrameLevel((gauge.foot or gauge.fill):GetFrameLevel() + 1)
    local shield = newBar(clip)
    shield:SetPoint("TOPLEFT", fillEnd, "TOPRIGHT", 0, 0)
    local heal = newBar(clip)
    heal:SetPoint("TOPLEFT", shield:GetStatusBarTexture(), "TOPRIGHT", 0, 0)

    local high = CreateFrame("Frame", nil, gauge.frame)
    high:SetClipsChildren(true)
    local over = newBar(high)

    local s, c = partyList.SHIELD, partyList.HEAL
    shield:SetStatusBarColor(s[1], s[2], s[3])
    over:SetStatusBarColor(s[1], s[2], s[3])
    heal:SetStatusBarColor(c[1], c[2], c[3], c[4])
    gauge.shield, gauge.heal, gauge.over, gauge.high = shield, heal, over, high
end

local function sizeGauge(gauge, owner, x, y, w, h)
    place(gauge.frame, "TOPLEFT", owner, x, y)
    gauge.frame:SetSize(w, h)
    local pad = 2 * gauge.inset
    gauge.w, gauge.h = w - pad, h - pad
    if not gauge.shield then return end
    -- Preserve the live fill texture anchors, including for secret values.
    -- Only Starlight places absorb overflow above the main health gauge.
    local rise = gauge.foot and h + 1 or 0
    gauge.shield:SetSize(gauge.w, gauge.h)
    gauge.heal:SetSize(gauge.w, gauge.h)
    place(gauge.high, "TOPLEFT", gauge.frame, 1, 1 - rise)
    gauge.high:SetSize(gauge.w, gauge.foot and gauge.h or 3)
    gauge.over:SetSize(gauge.w, gauge.h)
    gauge.over:ClearAllPoints()
    gauge.over:SetPoint("TOPLEFT", gauge.fill:GetStatusBarTexture(), "TOPRIGHT", -gauge.w, rise)
end

local function paintGauge(gauge, palette, tint)
    local shade = palette.shade
    for i, texture in ipairs(gauge.shades) do
        texture:SetVertexColor(shade[1], shade[2], shade[3], partyList.SHADE[i][2])
    end
    local track, fill, foot, outline = palette.track, palette.fill, palette.foot, palette.outline
    gauge.track:SetVertexColor(track[1], track[2], track[3])
    if tint then
        local shade = partyList.FOOT
        gauge.fill:SetStatusBarColor(tint[1], tint[2], tint[3])
        gauge.foot:SetStatusBarColor(tint[1]*shade, tint[2]*shade, tint[3]*shade)
    else
        gauge.fill:SetStatusBarColor(fill[1], fill[2], fill[3])
        gauge.foot:SetStatusBarColor(foot[1], foot[2], foot[3])
    end
    for _, edge in pairs(gauge.edges) do
        edge:SetVertexColor(outline[1], outline[2], outline[3])
    end
end

local function setGauge(gauge, max, value)
    local ease = Enum.StatusBarInterpolation.ExponentialEaseOut
    gauge.fill:SetMinMaxValues(0, max)
    gauge.fill:SetValue(value, ease)
    if gauge.foot then
        gauge.foot:SetMinMaxValues(0, max)
        gauge.foot:SetValue(value, ease)
    end
end

local function setShields(gauge, max, absorb, heal)
    gauge.shield:SetMinMaxValues(0, max)
    gauge.shield:SetValue(absorb)
    gauge.over:SetMinMaxValues(0, max)
    gauge.over:SetValue(absorb)
    gauge.heal:SetMinMaxValues(0, max)
    gauge.heal:SetValue(heal)
end

local function timerLook(core)
    local T = partyList.TIMER
    return { size = T.size, top = T.top, x = T.x, core = core, edge = core, shadow = 0, shadowAlpha = 0 }
end

partyList.OWN_LOOK = timerLook(partyList.OWN_TIMER)
partyList.OTHER_LOOK = timerLook(partyList.OTHER_TIMER)
partyList.LOOKS = { buff = partyList.OWN_LOOK, debuff = partyList.OTHER_LOOK }

local function initOwn(slot)
    xiv.TargetBar.initStatus(slot, "buff", partyList.OWN_LOOK, partyList.fit)
end

local function initOther(slot)
    xiv.TargetBar.initStatus(slot, "debuff", partyList.OTHER_LOOK, partyList.fit)
end

local function newSampleSlot(row, kind, fit)
    local slot = CreateFrame("Frame", nil, row.shelf)
    local icon, timer, _, cleanse = xiv.TargetBar.dressStatus(slot, kind, partyList.LOOKS[kind], fit)
    slot.icon, slot.timer, slot.cleanse, slot.fit = icon, timer, cleanse, fit
    slot:Hide()
    return slot
end

local function statusGap(fit)
    return xiv.TargetBar.snap(fit, partyList.STATUS.gap)
end

local function statusLayout(fit, index)
    local gap = statusGap(fit)
    return { elementSpacing = gap, lineSpacing = gap, groupSpacing = gap, layoutIndex = index }
end

local function newStatuses(row, index)
    local S = partyList.STATUS
    local auras = CreateFrame("AuraContainer", "AstraPadPartyStatuses" .. index, row.shelf, "CustomAuraContainerTemplate")
    auras:SetSize(1, 1)
    auras:SetPoint("TOPLEFT", row.shelf, "TOPLEFT", 0, 0)
    auras:SetFlowLayoutAnchorPoint("TOPLEFT")
    auras:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Right, AnchorUtil.FlowDirection.Down)
    auras:SetUnit(partyList.UNITS[index])
    auras:AddAuraGroup("debuffs", partyList.HARMFUL, { maxFrameCount = S.max, initializeFrame = initOther,
        layout = statusLayout(partyList.fit, 1) })
    auras:AddAuraGroup("buffs", partyList.HELPFUL, { maxFrameCount = S.max, initializeFrame = initOwn,
        layout = statusLayout(partyList.fit, 2) })
    auras:SetEnabled(false)
    return auras
end

local function placeMarks(row)
    local size, flat = partyList.ROW_SIZE, row.flat
    local icons = xiv.setting("partyJob")
    local insetX, insetY = flat and 2 or 6, flat and 3 or 2
    place(row.tile, "TOPLEFT", row, insetX, insetY)
    row.tile:SetSize(size.w - (flat and 4 or 16), size.h - 2*insetY)
    row.center:ClearAllPoints()
    if partyList.square then
        place(row.leader, "TOPLEFT", row, 9, 6)
        local side = row.compact.role:GetWidth() + 1
        row.center:SetSize(side, side)
        row.center:SetPoint("CENTER", row.compact.role, "CENTER")
        return
    end
    place(row.leader, "TOPLEFT", row, flat and 3 or 4.3, (flat or not icons) and 2 or 7.4*size.h/40)
    if icons then
        local icon = flat and row.compact.role or row.job
        local side = flat and icon:GetWidth()+1 or icon:GetWidth()*20/28.75
        row.center:SetSize(side, side)
        row.center:SetPoint("CENTER", icon, "CENTER")
    elseif flat then
        row.center:SetSize(21, 21)
        row.center:SetPoint("CENTER", row, "TOPLEFT", size.w - 92, 1 - size.h/2)
    else
        row.center:SetSize(14, 14)
        row.center:SetPoint("CENTER", row, "TOPLEFT", 9, -math.max(21, size.h/2))
    end
end

local function newRow(holder, index, name, fit)
    local R = partyList.ROW_SIZE
    local row
    if name then
        row = CreateFrame("Button", name, holder, "SecureUnitButtonTemplate")
        row:RegisterForClicks("AnyUp")
        row:SetAttribute("*type1", "target")
        row:SetAttribute("*type2", "togglemenu")
        row:SetScript("OnEnter", xiv.TargetBar.unitTip)
        row:SetScript("OnLeave", GameTooltip_Hide)
        row.xivPartyRow = true
    else
        row = CreateFrame("Frame", nil, holder)
    end
    row:SetSize(R.w, R.h)
    row.index = index
    local level = row:GetFrameLevel()

    local tile = CreateFrame("Frame", nil, row)
    tile:SetFrameLevel(level + 1)
    tile:EnableMouse(false)
    row.tile = tile

    local body = CreateFrame("Frame", nil, row)
    body:SetAllPoints(row)
    body:SetFrameLevel(level + 2)
    body:EnableMouse(false)
    body.row = row
    row.body = body

    -- Keep the original display intact under a single visibility toggle.
    -- Both looks share the same secure unit button, events and aura shelf.
    local classic = CreateFrame("Frame", nil, body)
    classic:SetAllPoints(body)
    classic:EnableMouse(false)
    row.classic = classic

    row.job = xiv.JobIcons.new(classic, "ARTWORK", 28.75, true)
    row.hp = newGauge(classic)
    addShields(row.hp)
    row.mp = newGauge(classic)
    row.cast = newGauge(classic)
    row.cast.frame:Hide()
    paintGauge(row.cast, partyList.CAST_GAUGE)

    local words = CreateFrame("Frame", nil, classic)
    words:SetAllPoints(row)
    words:SetFrameLevel(row.hp.frame:GetFrameLevel() + 4)
    row.words = words
    row.hp.high:SetFrameLevel(words:GetFrameLevel() + 1)

    local indicators = CreateFrame("Frame", nil, body)
    indicators:SetAllPoints(body)
    indicators:SetFrameLevel(words:GetFrameLevel() + 4)
    indicators:EnableMouse(false)
    local leader = indicators:CreateTexture(nil, "OVERLAY", nil, 3)
    leader:SetAtlas(partyList.LEADER_ATLAS)
    leader:SetSize(11, 11)
    leader:Hide()
    row.leader = leader

    local center = indicators:CreateTexture(nil, "OVERLAY", nil, 4)
    center:Hide()
    row.center = center

    -- Keep the badge and its number separate so all text is rendered by
    -- the client. The name follows the actual width of the level string.
    local A = xiv.Appearance
    row.box = words:CreateTexture(nil, "BACKGROUND")
    row.box:SetTexture(partyList.ATLAS)
    row.box:SetTexCoord(192 / 256, 1, 0.5, 1)
    row.box:SetSize(16, 16)
    row.indexText = words:CreateFontString(nil, "OVERLAY")
    A.face(row.indexText, partyList.DIGIT_FONT, 11, A.NUMBER, "", true)
    row.indexText:SetPoint("CENTER", row.box, "CENTER")
    row.indexText:SetText(index)
    row.indexText:SetTextColor(0.9, 1, 0.98)

    row.lv = G.new(words, partyList.NAME_FONT, 11, partyList.NAME_RINGS, A.TEXT)
    row.name = G.new(words, partyList.NAME_FONT, partyList.NAME_SIZE, partyList.NAME_RINGS, A.TEXT)
    A.place(row.name.fs, "LEFT", row.lv.fs, "RIGHT", 4, 0, partyList.CAP, 11)

    local size = partyList.NUMBER_SIZE
    row.health = G.new(words, partyList.DIGIT_FONT, size, partyList.NAME_RINGS, A.NUMBER)
    row.power = G.new(words, partyList.DIGIT_FONT, size, partyList.NAME_RINGS, A.NUMBER)

    row.castText = G.new(words, partyList.NAME_FONT, partyList.NAME_SIZE, partyList.CAST_RINGS, A.TEXT)
    G.paint(row.castText, partyList.CAST_TEXT)
    G.show(row.castText, false)

    row.original = { hp = row.hp, mp = row.mp, cast = row.cast, name = row.name,
        health = row.health, power = row.power, castText = row.castText }

    local shelf = CreateFrame("Frame", nil, body)
    shelf:SetSize(1, 1)
    row.shelf = shelf
    if name then
        row.statuses = newStatuses(row, index)
    end
    row.debuffSlot = newSampleSlot(row, "debuff", fit)
    row.debuffSlot.cleanse:Show()
    row.buffSlots = {}
    for i = 1, #partyList.SAMPLE_BUFFS do
        row.buffSlots[i] = newSampleSlot(row, "buff", fit)
    end

    row.unit = nil
    row.sample = nil
    row.state = nil
    row.dim = nil
    row.class = nil
    row.level = nil
    row.casting = false
    partyList.painted[#partyList.painted + 1] = row
    return row
end

-- Alternative rendering for the same five rows. Only the view changes;
-- the watch, unit attributes, targeting and order all stay on the row.
local function flatGauge(parent, inset)
    local frame = CreateFrame("Frame", nil, parent)
    local track = frame:CreateTexture(nil, "BACKGROUND")
    track:SetAllPoints()
    xiv.Theme.solid(track, 0.02, 0.025, 0.035, 0.97)
    local missing
    if inset > 0 then
        missing = frame:CreateTexture(nil, "BORDER")
        missing:SetPoint("TOPLEFT", frame, "TOPLEFT", inset, -inset)
        missing:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -inset, inset)
        xiv.Theme.solid(missing, 0.075, 0.085, 0.105, 1)
    end
    local fill = newBar(frame)
    fill:SetPoint("TOPLEFT", frame, "TOPLEFT", inset, -inset)
    fill:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -inset, inset)
    return { frame = frame, fill = fill, missing = missing, inset = inset }
end

local function compactRow(row)
    local panel = CreateFrame("Frame", nil, row.body)
    panel:SetAllPoints(row.body)
    panel:EnableMouse(false)
    -- Inset the stock border by a single unit vertically, leaving the space
    -- outside this panel for the persistent party target outline.
    local border = CreateFrame("Frame", nil, panel)
    border:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -1)
    border:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 0, 1)
    border:SetFrameLevel(panel:GetFrameLevel())
    border:EnableMouse(false)
    local hp = flatGauge(panel, 1)
    local gleam = hp.fill:CreateTexture(nil, "OVERLAY")
    gleam:SetAllPoints(hp.fill:GetStatusBarTexture())
    addShields(hp)
    hp.shield:SetStatusBarColor(0.58, 0.83, 1, 0.58)
    hp.over:SetStatusBarColor(0.64, 0.89, 1, 0.9)
    hp.high:SetFrameLevel(hp.fill:GetFrameLevel() + 2)

    local mp = flatGauge(panel, 0)
    local cast = flatGauge(panel, 0)
    mp.frame:SetFrameLevel(hp.high:GetFrameLevel() + 1)
    cast.frame:SetFrameLevel(mp.frame:GetFrameLevel())
    local words = CreateFrame("Frame", nil, panel)
    words:SetAllPoints(panel)
    words:SetFrameLevel(mp.frame:GetFrameLevel() + 2)
    words:EnableMouse(false)
    local role = words:CreateTexture(nil, "ARTWORK")
    local function label()
        local text = G.new(words, partyList.NAME_FONT, 13, {}, xiv.Appearance.TEXT)
        text.fs:SetShadowColor(0, 0, 0, 1)
        text.fs:SetShadowOffset(1, -1)
        return text
    end
    return { panel = panel, border = border, gleam = gleam, role = role, hp = hp, mp = mp, cast = cast,
        name = label(), castingName = label(), health = label(), castText = label() }
end

local function styleCompact(view)
    local w, h = partyList.ROW_SIZE.w, partyList.ROW_SIZE.h
    local square = partyList.square
    sizeGauge(view.hp, view.panel, 2, 3, w-4, h-6)
    sizeGauge(view.mp, view.panel, 3, h-7, w-6, 3)
    sizeGauge(view.cast, view.panel, 3, h-10, w-6, 2)
    local icon = square and math.floor(h/5) or math.min(28, h/2)
    view.role:SetSize(icon, icon)
    if square then
        place(view.role, "CENTER", view.panel, w/2, 6 + icon/2)
    else
        place(view.role, "CENTER", view.panel, 9 + icon/2, h/2-1)
    end
    local key = xiv.Theme.modern() and xiv.Theme.skinKey("party") or "xiv"
    view.skinKey = key
    view.border:SetShown(key ~= "ellesmere" and key ~= "xiv")
    view.gleam:SetShown(key == "forever" or key == "blizzard" or key == "xiv")
    -- Keep the live fill texture in place. The incoming heal and absorb
    -- bars are anchored to its edge and must track it across theme changes.
    local fill = view.hp.fill:GetStatusBarTexture()
    fill:SetTexture(key == "classic" and "Interface\\TargetingFrame\\UI-StatusBar" or partyList.WHITE)
    if key == "xiv" then
        xiv.Theme.solid(view.hp.missing, unpack(partyList.GAUGE.track))
        view.gleam:SetColorTexture(1, 1, 1)
        view.gleam:SetGradient("VERTICAL", CreateColor(0, 0.1, 0.25, 0.25), CreateColor(0.5, 0.85, 1, 0.24))
    elseif key == "ellesmere" then
        xiv.Theme.solid(view.hp.missing, 0.075, 0.085, 0.105, 1)
    else
        xiv.Theme.panel(view.border, false, "party")
        xiv.Theme.solid(view.hp.missing, xiv.Theme.background("party"))
        if key ~= "classic" then
            local r, g, b = xiv.Theme.accent("party")
            view.gleam:SetColorTexture(1, 1, 1)
            view.gleam:SetGradient("VERTICAL", CreateColor(0, 0, 0, 0.17), CreateColor(r, g, b, 0.19))
        end
    end
    local font = xiv.Theme.font(partyList.NAME_FONT)
    local x = xiv.setting("partyJob") and 17 + icon or 12
    -- With icons disabled, leave the ready-check marker just before HP.
    local right = w - (xiv.setting("partyJob") and 81 or 106)
    local function label(text, y, size, number)
        local fs, align = text.fs, number and "RIGHT" or "LEFT"
        xiv.Appearance.face(fs, font, size, number and xiv.Appearance.NUMBER or xiv.Appearance.TEXT, "", true, "none")
        if square then
            fs:SetJustifyH("CENTER")
            -- The combined target stripe covers the first eight units.
            fs:SetWidth(w - 18)
            place(fs, "CENTER", view.panel, w/2, y)
            return
        end
        fs:SetJustifyH(align)
        fs:SetWidth(number and 64 or right - x)
        place(fs, align, view.panel, number and w-11 or x, y)
    end
    if square then
        -- Keep HP stationary when a cast starts. Use the space between
        -- the role and HP for either one name or a name and a cast.
        local small = h < 80
        label(view.name, h/2-1, small and 12 or 14)
        label(view.castingName, h/2-9, small and 11 or 12)
        label(view.castText, h/2+3, small and 9 or 10)
        label(view.health, h/2+16, small and 12 or 13, true)
    else
        local middle = h/2-2
        label(view.name, middle, 14)
        label(view.castingName, middle-6, h < 40 and 11 or 12)
        label(view.castText, math.min(middle+6, h-15), h < 40 and 9 or 10)
        label(view.health, middle, 13, true)
    end
    view.castText.fs:SetTextColor(1, 0.92, 0.72)
    view.cast.fill:SetStatusBarColor(xiv.Theme.accent("party"))
end

local function styleStarlight(row)
    local view = row.original
    local w, h = partyList.ROW_SIZE.w, partyList.ROW_SIZE.h
    local k = h/40
    local icon = math.min(34, 28.75*k)
    row.job:SetSize(icon, icon)
    place(row.job, "CENTER", row, 24.775, 22.375*k)
    local inset = icon * xiv.JobIcons.ART_INSET
    row.job.art:ClearAllPoints()
    row.job.art:SetPoint("TOPLEFT", row.job, "TOPLEFT", inset, -inset)
    row.job.art:SetPoint("BOTTOMRIGHT", row.job, "BOTTOMRIGHT", -inset, inset)

    -- Keep the portrait square and the gap fixed. Give the remaining width to
    -- two equal gauges, with a single cast bar spanning both columns.
    local x = xiv.setting("partyJob") and 46 or 18
    local right = w-13.5
    local bar = (right-x-17.5)/2
    sizeGauge(view.hp, row, x, 28*k, bar, 7.5*k)
    sizeGauge(view.mp, row, right-bar, 28*k, bar, 7.5*k)
    sizeGauge(view.cast, row, x+3, 7.4*k, right-x-3.5, 5.6*k)
    place(row.box, "LEFT", row, x, 26*k-5)
    local function label(text, align, at, baseline, width)
        xiv.Appearance.place(text.fs, align, row, "TOPLEFT", at, -baseline, partyList.CAP)
        if width then constrain(text, width, align) end
    end
    label(row.lv, "LEFT", x+19, 26*k)
    constrain(view.name, right-x-62, "LEFT")
    label(view.health, "RIGHT", x+bar, h+0.5, bar)
    label(view.power, "RIGHT", right, h+0.5, bar)
    label(view.castText, "RIGHT", right-3.5, 25.5*k, right-x-6.5)
end

local function styleRow(row, flat)
    row:SetSize(partyList.ROW_SIZE.w, partyList.ROW_SIZE.h)
    if flat then
        row.compact = row.compact or compactRow(row)
        styleCompact(row.compact)
    else
        styleStarlight(row)
    end
    row.classic:SetShown(not flat)
    if row.compact then row.compact.panel:SetShown(flat) end
    row.flat = flat
    local view = flat and row.compact or row.original
    for key in pairs(row.original) do row[key] = view[key] end
    row.level, row.dim = nil, nil
    xiv.Party.restyle(row.tile, flat)
end

local function setLevel(row, level)
    if row.flat then return end
    local text = "Lv ?"
    if not xiv.isSecret(level) and level and level > 0 then
        text = "Lv " .. level
    end
    if row.level == text then return end
    row.level = text
    G.set(row.lv, text)
end

local roles = { TANK = "UI-LFG-RoleIcon-Tank", HEALER = "UI-LFG-RoleIcon-Healer", DAMAGER = "UI-LFG-RoleIcon-DPS" }

local function setJob(row, class, unit)
    if xiv.isSecret(class) then class = nil end
    row.jobClass, row.jobUnit = class, unit
    if row.flat then
        local icon = row.compact.role
        -- Show only actual role assignments. Use the class icon for players
        -- without an assigned role instead of guessing one from their class.
        local role = unit and xiv.ask(UnitGroupRolesAssigned, unit) or nil
        if row.sample then role = row.sample.role end
        local atlas = roles[role]
        local coords = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
        row.compact.hasRole = true
        if atlas and (not C_Texture or not C_Texture.GetAtlasInfo or xiv.ask(C_Texture.GetAtlasInfo, atlas)) then
            icon:SetAtlas(atlas)
        elseif coords then
            icon:SetTexture(xiv.JobIcons.WOW)
            icon:SetTexCoord(unpack(coords))
        else
            row.compact.hasRole = false
            icon:Hide()
            return
        end
        icon:SetShown(xiv.setting("partyJob") and not row.center:IsShown())
        return
    end
    local icon = xiv.setting("partyJob") and xiv.JobIcons.of(class) or nil
    if icon then
        xiv.JobIcons.paint(row.job, icon, unit, class, xiv.setting("partyPortrait"))
    end
    xiv.JobIcons.show(row.job, icon ~= nil)
end

local function classLook(class)
    local look = partyList.looks[class]
    if look then
        return look
    end

    local core, edge, fill = xiv.Appearance.classTints(class)
    look = {
        text = { core = core, halo = partyList.TEXT.halo, edge = edge },
        fill = fill,
    }
    partyList.looks[class] = look
    return look
end

local darkFill = {0.45, 0.51, 0.6}

local function paint(row, dim, class)
    if not RAID_CLASS_COLORS or not RAID_CLASS_COLORS[class] then class = nil end
    if row.dim == dim and row.class == class then
        return
    end
    row.dim, row.class = dim, class
    local style = xiv.setting("partyFill")
    if row.flat then
        local r, g, b = xiv.Theme.accent("party")
        if style == "dark" then
            r, g, b = unpack(darkFill)
        elseif style ~= "accent" and class then
            local color = RAID_CLASS_COLORS[class]
            r, g, b = color.r, color.g, color.b
        end
        if dim then r, g, b = 0.33, 0.36, 0.4 end
        row.hp.fill:SetStatusBarColor(0.055 + 0.41 * r, 0.06 + 0.41 * g, 0.075 + 0.41 * b)
        row.compact.role:SetDesaturated(dim)
        local value = dim and 0.62 or 1
        row.name.fs:SetTextColor(value, value, value)
        row.compact.castingName.fs:SetTextColor(value, value, value)
        row.health.fs:SetTextColor(value, value, value)
        return
    end
    local text, gauge, fill = partyList.TEXT, partyList.GAUGE
    if dim then
        text, gauge = partyList.DIM_TEXT, partyList.DIM_GAUGE
    else
        -- Starlight keeps its bright edge, shaded foot and independent
        -- name colors. Health color affects only the live HP gauge.
        if class and xiv.setting("partyColors") == partyList.PLUS then text = classLook(class).text end
        if style == "dark" then
            fill = darkFill
        elseif style == "accent" then
            fill = {xiv.Theme.accent("party")}
        elseif class then
            fill = classLook(class).fill
        end
    end
    G.paint(row.name, text)
    G.paint(row.health, text)
    G.paint(row.power, text)
    G.paint(row.lv, text)
    paintGauge(row.hp, gauge, fill)
    paintGauge(row.mp, dim and partyList.DIM_GAUGE or partyList.GAUGE)
    xiv.JobIcons.desaturate(row.job, dim)
end

local function showCast(row, on)
    row.casting = on
    row.cast.frame:SetShown(on)
    G.show(row.castText, on)
    G.show(row.name, not on)
    if row.flat then
        G.show(row.compact.castingName, on)
        return
    end
    row.box:SetShown(not on)
    row.indexText:SetShown(not on)
    G.show(row.lv, not on)
end

local function setCenter(row, atlas)
    if row.flat then
        row.compact.role:SetShown(not atlas and xiv.setting("partyJob") and row.compact.hasRole == true)
    end
    if atlas then
        row.center:SetAtlas(atlas)
        row.center:Show()
    else
        row.center:Hide()
    end
end

local function setName(row, name)
    G.set(row.name, name)
    if row.flat then G.set(row.compact.castingName, name) end
end

local function readName(row)
    local first, last = UnitName(row.unit)
    if not row.flat and type(last) == "string" and last ~= "" then
        setName(row, first .. " " .. last)
    else
        setName(row, first)
    end
end

local function readState(row)
    local unit = row.unit
    local _, class = UnitClass(unit)
    if xiv.isSecret(class) then
        class = nil
    end
    local dead, offline = xiv.ask(UnitIsDeadOrGhost, unit), xiv.ask(UnitIsConnected, unit) == false
    row.stateText = offline and "Offline" or dead and "Dead" or nil
    paint(row, row.stateText ~= nil, class)
end

local function rangeAlpha()
    return (100 - xiv.setting("partyRange")) / 100
end

local function readRange(row)
    local unit = row.unit
    if UnitIsUnit(unit, "player") then
        row.body:SetAlpha(1)
        return
    end
    row.body:SetAlphaFromBoolean(UnitInRange(unit), 1, rangeAlpha())
end

local function readHealth(row)
    local unit = row.unit
    local max = UnitHealthMax(unit)
    local health = UnitHealth(unit)
    local absorb = UnitGetTotalAbsorbs(unit)
    if type(absorb) == "nil" then
        absorb = 0
    end
    local heal = UnitGetIncomingHeals(unit)
    if type(heal) == "nil" then
        heal = 0
    end
    setGauge(row.hp, max, health)
    setShields(row.hp, max, absorb, heal)
    if row.flat and row.stateText then
        G.set(row.health, row.stateText)
    elseif xiv.setting("partyHealth") == partyList.PERCENT and type(UnitHealthPercent) == "function"
        and CurveConstants and CurveConstants.ScaleTo100 then
        setPercent(row.health, UnitHealthPercent(unit, true, CurveConstants.ScaleTo100))
    else
        setNumber(row.health, health)
    end
end

local function readPower(row)
    local unit = row.unit
    local power = UnitPower(unit)
    setGauge(row.mp, UnitPowerMax(unit), power)
    if row.power then setNumber(row.power, power) end
end

local function showPower(row, mana, token)
    local which = xiv.setting("partyPower")
    local on = which == "all" or (which == "mana" and mana)
    row.mp.frame:SetShown(on)
    if row.flat then
        local color = PowerBarColor and token and PowerBarColor[token]
        if color and color.r then
            row.mp.fill:SetStatusBarColor(color.r, color.g, color.b)
        elseif mana then
            row.mp.fill:SetStatusBarColor(0.2, 0.55, 1)
        else
            row.mp.fill:SetStatusBarColor(0.94, 0.35, 0.24)
        end
    else
        G.show(row.power, on)
    end
end

local function readPowerType(row)
    local kind, token = UnitPowerType(row.unit)
    if xiv.isSecret(token) then token = nil end
    showPower(row, xiv.isSecret(kind) or kind == partyList.MANA, token)
    readPower(row)
end

local function readCast(row)
    if not xiv.setting("partyCasts") then
        showCast(row, false)
        return
    end
    local unit = row.unit
    local name = UnitCastingInfo(unit)
    local channel = false
    if type(name) == "nil" then
        name = UnitChannelInfo(unit)
        channel = true
    end
    if type(name) == "nil" then
        showCast(row, false)
        return
    end
    local duration = channel and UnitChannelDuration(unit) or UnitCastingDuration(unit)
    local direction = Enum.StatusBarTimerDirection
    local immediate = Enum.StatusBarInterpolation.Immediate
    local way = channel and direction.RemainingTime or direction.ElapsedTime
    row.cast.fill:SetTimerDuration(duration, immediate, way)
    if row.cast.foot then row.cast.foot:SetTimerDuration(duration, immediate, way) end
    G.set(row.castText, name)
    showCast(row, true)
end

local function readCenter(row)
    local unit = row.unit
    local ready = xiv.ask(GetReadyCheckStatus, unit)
    local atlas = ready and partyList.READY[ready]
    if not atlas and xiv.ask(C_IncomingSummon.HasIncomingSummon, unit) then
        local status = xiv.ask(C_IncomingSummon.IncomingSummonStatus, unit)
        atlas = status and partyList.SUMMON[status]
    end
    if not atlas and xiv.ask(UnitHasIncomingResurrection, unit) then
        atlas = partyList.REZ
    end
    setCenter(row, atlas)
end

local function readLeader(row)
    row.leader:SetShown(xiv.ask(UnitIsGroupLeader, row.unit) == true)
end

-- Draw only the visible rows. Group events may arrive a frame before the
-- visibility driver catches up, so check the group as well as the frame.
local function displayed(row)
    return row.unit and row.body:IsVisible() and
        (partyList.testing or (partyList.live and IsInGroup() and not IsInRaid()))
end

local function clearPending(body)
    local pending = body.row.pendingPaint
    if pending then
        body.row.pendingPaint = nil
        body:SetScript("OnUpdate", nil)
    end
    return pending
end

local function readUnit(row, refreshAuras)
    local pending = clearPending(row.body)
    local unit = row.unit
    row.paintedGUID = xiv.ask(UnitGUID, unit)
    local _, class = UnitClass(unit)
    setJob(row, class, unit)
    setLevel(row, UnitLevel(unit))
    readName(row)
    readState(row)
    readRange(row)
    readHealth(row)
    readPowerType(row)
    readCast(row)
    readCenter(row)
    readLeader(row)
    if refreshAuras or pending == "full" then row.statuses:UpdateAllAuras() end
end

local function readPortrait(row)
    setJob(row, row.jobClass, row.unit)
end

-- HP, maximum, absorbs and incoming heals often change together. Coalesce
-- the notifications, never cache or compare potentially secret values.
local function flushPaint(body)
    local row = body.row
    if not displayed(row) or not UnitExists(row.unit) then
        clearPending(body)
    elseif row.pendingPaint == "full" then
        readUnit(row)
    else
        clearPending(body)
        readHealth(row)
    end
end

local function queueHealth(row)
    if row.pendingPaint then return end
    row.pendingPaint = "health"
    row.body:SetScript("OnUpdate", flushPaint)
end

local function showUnit(body)
    local row = body.row
    if displayed(row) and UnitExists(row.unit) then readUnit(row, true) end
end

local function refreshRosterRow(row)
    if not displayed(row) then return end
    -- Replace visible identity immediately where the client exposes it.
    -- Repeated signals and restricted identities share the next paint.
    local guid = xiv.ask(UnitGUID, row.unit)
    if guid and row.paintedGUID ~= guid then
        readUnit(row, true)
        return
    end
    if not row.pendingPaint then row.body:SetScript("OnUpdate", flushPaint) end
    row.pendingPaint = "full"
end

partyList.HANDLERS = {}
for _, event in ipairs(partyList.HEALTH_EVENTS) do
    partyList.HANDLERS[event] = queueHealth
end
for _, event in ipairs(partyList.POWER_EVENTS) do
    partyList.HANDLERS[event] = readPower
end
partyList.HANDLERS.UNIT_DISPLAYPOWER = readPowerType
for _, event in ipairs(partyList.STATE_EVENTS) do
    partyList.HANDLERS[event] = function(row)
        readState(row)
        queueHealth(row)
    end
end
partyList.HANDLERS.UNIT_CONNECTION = function(row)
    readState(row)
    queueHealth(row)
    readPortrait(row)
end
for event in pairs(xiv.TargetBar.CAST_EVENTS) do
    partyList.HANDLERS[event] = readCast
end
partyList.HANDLERS.UNIT_NAME_UPDATE = function(row)
    readName(row)
    local _, class = UnitClass(row.unit)
    setJob(row, class, row.unit)
    readState(row)
end
partyList.HANDLERS.UNIT_PORTRAIT_UPDATE = readPortrait
partyList.HANDLERS.UNIT_MODEL_CHANGED = readPortrait
partyList.HANDLERS.UNIT_LEVEL = function(row)
    setLevel(row, UnitLevel(row.unit))
end
partyList.HANDLERS.UNIT_IN_RANGE_UPDATE = readRange

local function onRowEvent(body, event)
    if not displayed(body.row) then return end
    partyList.HANDLERS[event](body.row)
end

local function hideSampleSlots(row)
    row.debuffSlot:Hide()
    for _, slot in ipairs(row.buffSlots) do
        slot:Hide()
    end
end

local function bindUnit(row, unit)
    clearPending(row.body)
    row.paintedGUID = nil
    row.unit = unit
    row.sample = nil
    row.state = nil
    row:SetAttribute("unit", unit)
    row.body:UnregisterAllEvents()
    hideSampleSlots(row)
    if not unit then
        row.statuses:SetEnabled(false)
        return
    end
    for event in pairs(partyList.HANDLERS) do
        pcall(row.body.RegisterUnitEvent, row.body, event, unit)
    end
    row.statuses:SetUnit(unit)
    row.statuses:SetEnabled(true)
end

local function bindSample(row, sample)
    bindUnit(row, nil)
    row.sample = sample
    row.state = partyList.STATES[1]
end

local function placeSlot(slot, row, column)
    local fit = slot.fit
    local anchor = partyList.statusLeft and "TOPRIGHT" or "TOPLEFT"
    local dx = column * (fit.w + statusGap(fit))
    slot:ClearAllPoints()
    slot:SetPoint(anchor, row.shelf, anchor, partyList.statusLeft and -dx or dx, 0)
    slot:Show()
end

local function statusesShow(group)
    local which = xiv.setting("partyStatuses")
    return which == "all" or which == group
end

local function sampleStatuses(row, state)
    hideSampleSlots(row)
    if state.dead or state.offline then
        return
    end
    local column = 0
    local sample = row.sample
    if statusesShow("debuffs") and (state.dispel or (state.harmful and not xiv.setting("partyDispellable"))) then
        local slot = row.debuffSlot
        slot.cleanse:SetShown(state.dispel == true)
        slot.icon:SetTexture(sample.debuff)
        slot.timer:SetText("8")
        placeSlot(slot, row, column)
        column = column + 1
    end
    if not statusesShow("buffs") then
        return
    end
    local filter, max = xiv.setting("partyBuffFilter"), xiv.setting("partyStatusMax")
    local count = 0
    for _, buff in ipairs(partyList.SAMPLE_BUFFS) do
        if filter == "all" or (not buff.other and (filter ~= "hots" or buff.hot)) then
            count = count + 1
            local slot = row.buffSlots[count]
            slot.icon:SetTexture(buff.icon)
            slot.timer:SetText(buff.timer)
            placeSlot(slot, row, column)
            column = column + 1
            if count >= max then break end
        end
    end
end

local function showSample(row, state)
    row.state = state
    local sample = row.sample
    setJob(row, sample.class)
    setLevel(row, UnitLevel("player"))
    setName(row, sample.name)
    G.set(row.castText, sample.cast)
    local max = sample.health
    local share = state.health or 1
    local health = math.floor(share * max + 0.5)
    paint(row, state.dead == true or state.offline == true, sample.class)
    setGauge(row.hp, max, health)
    setShields(row.hp, max, (state.shield or 0) * max, (state.heal or 0) * max)
    if row.flat and (state.offline or state.dead) then
        G.set(row.health, state.offline and "Offline" or "Dead")
    elseif xiv.setting("partyHealth") == partyList.PERCENT then
        setPercent(row.health, math.floor(share * 100 + 0.5))
    else
        setNumber(row.health, health)
    end
    local power = math.floor(sample.power * partyList.POWER_SHARE + 0.5)
    setGauge(row.mp, sample.power, power)
    if row.power then setNumber(row.power, power) end
    showPower(row, sample.mana)
    row.body:SetAlpha(state.far and rangeAlpha() or 1)
    row.leader:SetShown(state.leader == true)
    local atlas = nil
    if state.ready then
        atlas = partyList.READY[state.ready]
    elseif state.summon then
        atlas = partyList.SUMMON[state.summon]
    elseif state.rez then
        atlas = partyList.REZ
    end
    setCenter(row, atlas)
    local casting = state.casting == true and xiv.setting("partyCasts")
    showCast(row, casting)
    if casting then
        row.cast.fill:SetMinMaxValues(0, 1)
        if row.cast.foot then row.cast.foot:SetMinMaxValues(0, 1) end
    end
    sampleStatuses(row, state)
end

function partyList.stateFor(index, phase)
    local states = partyList.STATES
    return states[(phase + (index - 2) * partyList.STATE_STRIDE) % #states + 1]
end

local function tick()
    local rows = partyList.rows
    local since = GetTime() - partyList.started
    local phase = math.floor(since / partyList.STATE_TIME)
    if phase ~= partyList.phase then
        partyList.phase = phase
        for index = 2, partyList.ROWS do
            showSample(rows[index], partyList.stateFor(index, phase))
        end
    end
    local progress = (since % partyList.CAST_TIME) / partyList.CAST_TIME
    for index = 2, partyList.ROWS do
        local row = rows[index]
        if row.casting then
            row.cast.fill:SetValue(progress)
            if row.cast.foot then row.cast.foot:SetValue(progress) end
        end
    end
end

-- Never rebind the secure buttons or their aura containers for sorting.
-- All five indices stay in the traversal, even if a member joins mid-fight.
local rolePriority = { TANK = 1, HEALER = 2, DAMAGER = 3 }
local function arrange(rows)
    local mode = xiv.setting("partyOrder")
    local order, weight = {}, {}
    for index, row in ipairs(rows) do
        order[index] = index
        if mode == "self" and index == 1 then
            weight[index] = 0
        elseif mode == "roles" or mode == "self" then
            if row.sample then
                weight[index] = rolePriority[row.sample.role] or 4
            elseif row.unit and xiv.ask(UnitExists, row.unit) then
                weight[index] = rolePriority[xiv.ask(UnitGroupRolesAssigned, row.unit)] or 4
            else
                weight[index] = 5
            end
        end
    end
    if mode == "roles" or mode == "self" then
        table.sort(order, function(a, b)
            if weight[a] == weight[b] then return a < b end
            return weight[a] < weight[b]
        end)
    end
    local old = partyList.order
    for pos, index in ipairs(order) do
        if not old or old[pos] ~= index then
            partyList.order = order
            xiv.PartyNav.syncOrder()
            return true
        end
    end
end

-- Before variable heights, spacing was the distance between two row starts
-- with a fixed 40-pixel height. Preserve that gap on existing characters.
function partyList.rowGap()
    return math.max(0, xiv.setting("partySpacing") - xiv.DEFAULTS.partySpacing)
end

local function rowOffset(index)
    if xiv.setting("partyGrow") == partyList.UP then
        return (partyList.ROWS - index) * partyList.ROW_SIZE.pitch
    end
    return (index - 1) * partyList.ROW_SIZE.pitch
end

local function placeRows(rows, parent, grid, onlyOrder)
    if not arrange(rows) and onlyOrder then return end
    for position, index in ipairs(partyList.order) do
        local row = rows[index]
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -xiv.TargetBar.snap(grid, rowOffset(position)))
        row.indexText:SetText(position)
        if not onlyOrder then placeMarks(row) end
    end
end

-- Keep the unit button where the player put it. Reserve the full enabled
-- aura count so a new debuff never moves the shelf in the middle of combat.
function partyList.placeStatuses(force)
    local size, snap = partyList.ROW_SIZE, xiv.TargetBar.snap
    local grid, fit = partyList.grid, partyList.fit
    local scale = xiv.setting("partyStatusSize") / 100
    local x, y = size.w - 3, math.max(0.5, (size.h - 40)/2 + 0.5)
    if partyList.flat then x, y = size.w + 5, size.h/2 - 16 * scale end
    local groups = (statusesShow("buffs") and 1 or 0) + (statusesShow("debuffs") and 1 or 0)
    local span = groups * xiv.setting("partyStatusMax") * (fit.w + statusGap(fit)) * scale
    local screen = xiv.Layout.width()
    local k = xiv.setting("partyScale") / 100
    local free = screen - size.w * k
    local side = xiv.Layout.SIDES[xiv.setting("partyAt")]
    local left = free * (side[1]+1)/2 + xiv.setting("partyX")
    local mirror = groups > 0 and left > free/2 and left + (x+span)*k > screen
    local changed = partyList.statusLeft ~= mirror
    if not changed and not force then return end
    partyList.statusLeft = mirror
    local anchor = mirror and "TOPRIGHT" or "TOPLEFT"
    if mirror then x = -5 end
    for _, row in ipairs(partyList.rows) do
        row.shelf:ClearAllPoints()
        row.shelf:SetPoint(anchor, row, "TOPLEFT", snap(grid, x) / scale, -snap(grid, y) / scale)
        if changed then
            local auras, flow = row.statuses, AnchorUtil.FlowDirection
            auras:ClearAllPoints()
            auras:SetPoint(anchor, row.shelf, anchor, 0, 0)
            auras:SetFlowLayoutAnchorPoint(anchor)
            auras:SetFlowLayoutGrowthDirection(mirror and flow.Left or flow.Right, flow.Down)
            if row.sample then sampleStatuses(row, row.state) end
        end
    end
end

local function filterStatuses(row, fit)
    local auras = row.statuses
    local max = xiv.setting("partyStatusMax")
    auras:SetFlowLayoutMaximumLineSize(2 * max * (fit.w + statusGap(fit)))
    local groups = xiv.setting("partyStatuses")
    local filter = xiv.setting("partyBuffFilter")
    local dispel = xiv.setting("partyDispellable")
    if row.statusGroups == groups and row.buffFilter == filter and row.dispelOnly == dispel and row.statusMax == max then
        return
    end
    -- Keep the spell list on its own group. Allocate it once, only when
    -- requested, so switching to unrestricted buffs never retains a HoT filter.
    local buffs = statusesShow("buffs")
    local hots = buffs and filter == "hots"
    if hots and not row.hasHots then
        auras:AddAuraGroup("hots", partyList.HELPFUL, { maxFrameCount = max, initializeFrame = initOwn,
            candidateFilters = { includeSpellIDs = hotIDs }, layout = statusLayout(fit, 3) })
        row.hasHots = true
    end
    auras:SetAuraGroupFilterString("debuffs", dispel and partyList.DISPELLABLE or partyList.HARMFUL)
    auras:SetAuraGroupFilterString("buffs", filter == "all" and "HELPFUL" or partyList.HELPFUL)
    auras:SetAuraGroupMaxFrameCount("debuffs", max)
    auras:SetAuraGroupMaxFrameCount("buffs", max)
    auras:SetAuraGroupEnabled("debuffs", statusesShow("debuffs"))
    auras:SetAuraGroupEnabled("buffs", buffs and not hots)
    if row.hasHots then
        auras:SetAuraGroupMaxFrameCount("hots", max)
        auras:SetAuraGroupEnabled("hots", hots)
    end
    row.statusGroups, row.buffFilter, row.dispelOnly, row.statusMax = groups, filter, dispel, max
    if row.unit and displayed(row) then auras:UpdateAllAuras() end
end

local function fitStatuses()
    local fit, rows = partyList.fit, partyList.rows
    local scale = xiv.setting("partyStatusSize") / 100
    for _, row in ipairs(rows) do
        row.shelf:SetScale(scale)
    end
    if xiv.TargetBar.fitTo(fit, rows[1].shelf) then
        for _, row in ipairs(rows) do
            row.statuses:SetAuraGroupLayout("debuffs", statusLayout(fit, 1))
            row.statuses:SetAuraGroupLayout("buffs", statusLayout(fit, 2))
            if row.hasHots then row.statuses:SetAuraGroupLayout("hots", statusLayout(fit, 3)) end
        end
        xiv.TargetBar.restyleStatuses()
    end
    partyList.placeStatuses(true)
    for _, row in ipairs(rows) do
        filterStatuses(row, fit)
    end
end

local function restyleRows()
    for _, row in ipairs(partyList.rows) do
        if row.unit then
            if displayed(row) and UnitExists(row.unit) then
                readUnit(row)
            end
        elseif row.sample then
            showSample(row, row.state)
        end
    end
end

local holder = CreateFrame("Frame", "AstraPadPartyList", UIParent, "SecureHandlerStateTemplate")
xiv.Layout.add("party", holder)
holder:SetFrameStrata("LOW")
holder:Hide()
partyList.holder = holder

for index = 1, partyList.ROWS do
    local row = newRow(holder, index, "AstraPadPartyRow" .. index, partyList.fit)
    row.body:SetScript("OnEvent", onRowEvent)
    row.body:SetScript("OnShow", showUnit)
    row.body:SetScript("OnHide", clearPending)
    xiv.Party.prepare(row.tile)
    partyList.rows[index] = row
end

function partyList.layout()
    if InCombatLockdown() then
        partyList.layoutPending = true
        return
    end
    partyList.layoutPending = false
    local size = partyList.ROW_SIZE
    local square = xiv.setting("partyShape") == "square"
    local w, h = xiv.setting("partyWidth"), xiv.setting("partyHeight")
    if square then
        w = xiv.setting("partySquareSize")
        h = w
    end
    local resized = size.w ~= w or size.h ~= h
    size.w, size.h, size.pitch = w, h, h + partyList.rowGap()
    local modern = xiv.Theme.modern()
    local flat = modern or square
    local key = modern and xiv.Theme.skinKey("party") or "xiv"
    if partyList.skinKey ~= key or partyList.square ~= square or partyList.restylePending or resized then
        partyList.skinKey = key
        partyList.square = square
        partyList.flat, partyList.restylePending = flat, false
        xiv.TargetBar.flat = modern
        for _, row in ipairs(partyList.rows) do styleRow(row, flat) end
        xiv.TargetBar.restyleStatuses()
    end
    local k = xiv.Layout.scale("party")
    holder:SetScale(k)
    holder:SetSize(w, (partyList.ROWS - 1) * size.pitch + h)
    xiv.Layout.anchor(holder, "party", k)
    xiv.TargetBar.align(holder, "LEFT")
    holder:SetAlpha((100 - xiv.setting("partyAlpha")) / 100)

    xiv.TargetBar.fitTo(partyList.grid, holder)
    placeRows(partyList.rows, holder, partyList.grid)
    fitStatuses()
    restyleRows()
end

function partyList.restyle()
    partyList.restylePending = true
    partyList.layout()
end

function partyList.shows()
    return xiv.setting("partyList") == "ffxiv"
end


-- Only the stock five-player frame goes behind this visibility gate.
-- Keep it available for every other group type. Never reparent raid frames.
local veil = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
veil:SetAllPoints(UIParent)
RegisterStateDriver(veil, "visibility", "[@raid1,exists] show; [@party1,exists] hide; show")
local previousParent

function partyList.veilGame(on)
    if InCombatLockdown() then
        partyList.refreshPending = true
        return
    end
    local frame = rawget(_G, "PartyFrame")
    if not frame then return end
    if on and frame:GetParent() ~= veil then
        previousParent = frame:GetParent()
        frame:SetParent(veil)
    elseif not on and frame:GetParent() == veil then
        frame:SetParent(previousParent or UIParent)
        previousParent = nil
    end
end

local function ownEntries()
    local list = {}
    for _, row in ipairs(partyList.rows) do
        list[#list + 1] = { frame = row.tile, unit = row.unit }
    end
    return list
end

local function bindLive()
    for index, row in ipairs(partyList.rows) do
        bindUnit(row, partyList.UNITS[index])
        if index > 1 then
            RegisterUnitWatch(row)
        else
            row:Show()
        end
    end
    RegisterStateDriver(holder, "visibility", partyList.PARTY_ONLY)
    partyList.live = true
    partyList.layout()
    xiv.Party.own = ownEntries()
end

local function unbindLive()
    for index, row in ipairs(partyList.rows) do
        if index > 1 then
            UnregisterUnitWatch(row)
        end
        bindUnit(row, nil)
        row:Hide()
    end
    partyList.live = false
    UnregisterStateDriver(holder, "visibility")
    holder:Hide()
    xiv.Party.own = nil
end

local function applyLive()
    local on = partyList.shows()
    partyList.veilGame(on and not partyList.testing)
    if partyList.testing then
        return
    end
    if on == partyList.live then
        if on then
            partyList.layout()
        end
        return
    end
    if on then
        bindLive()
    else
        unbindLive()
    end
    xiv.PartyNav.refresh()
    xiv.Party.update()
end

function partyList.refresh()
    if InCombatLockdown() then
        partyList.refreshPending = true
        return
    end
    partyList.refreshPending = false
    applyLive()
end

function partyList.changed()
    for _, row in ipairs(partyList.rows) do
        setJob(row, row.jobClass, row.jobUnit)
    end
    partyList.refresh()
end

local function samplesForParty()
    local list = {}
    for index, row in ipairs(partyList.rows) do
        list[index] = { frame = row.tile, unit = row.unit, sample = row.sample and index or nil }
    end
    return list
end

local function applyTest(on)
    partyList.testing = on
    local rows = partyList.rows
    if on then
        if partyList.live then
            unbindLive()
        end
        bindUnit(rows[1], "player")
        rows[1]:Show()
        for index = 2, partyList.ROWS do
            bindSample(rows[index], partyList.SAMPLES[index - 1])
            rows[index]:Show()
        end
        partyList.started = GetTime()
        partyList.phase = nil
        partyList.layout()
        partyList.veilGame(false)
        RegisterStateDriver(holder, "visibility", partyList.TEST_ONLY)
        tick()
        holder:SetScript("OnUpdate", tick)
        xiv.Party.samples = samplesForParty()
    else
        holder:SetScript("OnUpdate", nil)
        UnregisterStateDriver(holder, "visibility")
        holder:Hide()
        for _, row in ipairs(rows) do
            bindUnit(row, nil)
        end
        xiv.Party.samples = nil
        partyList.live = false
        applyLive()
    end
    xiv.PartyNav.refresh()
    xiv.Party.update()
end


function partyList.preview(enabled)
    enabled = enabled and true or false
    if partyList.testing == enabled then return true end
    if InCombatLockdown() or (enabled and IsInGroup()) then return false end
    applyTest(enabled)
    return true
end

function partyList.toggleTest()
    if InCombatLockdown() or IsInGroup() then
        xiv.say("Test the party list while solo and out of combat.")
        return
    end
    applyTest(not partyList.testing)
    if partyList.testing then
        xiv.say("Showing four sample teammates. Type /astrapad test party again to stop.")
    else
        xiv.say("Party list test off.")
    end
end

local function stopTest()
    if not partyList.testing then return end
    if InCombatLockdown() then
        partyList.testPending = true
    else
        applyTest(false)
    end
end

xiv.on("PLAYER_REGEN_DISABLED", stopTest)

local function refreshLive(fn)
    for _, row in ipairs(partyList.rows) do
        if displayed(row) and UnitExists(row.unit) then
            fn(row)
        end
    end
end

xiv.on("READY_CHECK", function()
    refreshLive(readCenter)
end)

xiv.on("READY_CHECK_CONFIRM", function()
    refreshLive(readCenter)
end)

xiv.on("READY_CHECK_FINISHED", function()
    refreshLive(readCenter)
end)

xiv.on("INCOMING_SUMMON_CHANGED", function()
    refreshLive(readCenter)
end)

xiv.on("INCOMING_RESURRECT_CHANGED", function()
    refreshLive(readCenter)
end)

xiv.on("PARTY_LEADER_CHANGED", function()
    refreshLive(readLeader)
end)

local function updateOrder()
    if xiv.setting("partyOrder") == "group" or IsInRaid() then return end
    if InCombatLockdown() then
        partyList.layoutPending = true
    else
        placeRows(partyList.rows, holder, partyList.grid, true)
    end
end

xiv.on("PLAYER_ROLES_ASSIGNED", function()
    if partyList.flat or xiv.setting("partyPortrait") == "model" then refreshLive(readPortrait) end
    updateOrder()
end)

xiv.on("GROUP_ROSTER_UPDATE", function()
    if IsInGroup() then stopTest() end
    if IsInRaid() then return end
    if not partyList.live then
        refreshLive(readLeader)
        return
    end
    updateOrder()
    for _, row in ipairs(partyList.rows) do
        refreshRosterRow(row)
    end
end)

xiv.on("PLAYER_REGEN_ENABLED", function()
    if partyList.testPending then
        partyList.testPending = false
        if partyList.testing then applyTest(false) end
    end
    if partyList.refreshPending then
        partyList.refresh()
    end
    if partyList.layoutPending then
        partyList.layout()
    end
end)

local function repaint()
    partyList.looks = {}
    for _, row in ipairs(partyList.painted) do
        local dim, class = row.dim, row.class
        if dim ~= nil then
            row.dim = nil
            paint(row, dim, class)
        end
    end
end

xiv.Appearance.watch(repaint)

xiv.on("PLAYER_ENTERING_WORLD", function()
    -- Refresh lays out a live list, including the first time we bind it.
    if partyList.testing or not partyList.shows() then partyList.layout() end
    partyList.refresh()
end)
xiv.on("UI_SCALE_CHANGED", partyList.layout)
xiv.on("DISPLAY_SIZE_CHANGED", partyList.layout)
