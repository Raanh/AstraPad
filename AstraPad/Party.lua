local _, xiv = ...

local party = {}
xiv.Party = party

party.STYLES = {
    hard = { file = "PartyHard", margin = 16, outset = 6 },
    soft = { file = "PartySoft", margin = 16, outset = 6 },
    both = { file = "PartyBoth", margin = 16, outset = 6 },
}
party.KINDS = { "hard", "soft", "both" }

-- Only our own five tiles are candidates. Create every visual before combat,
-- so changing the selection only toggles unprotected child overlays.
party.marks = {}

local function overlay(frame, style)
    local mark = CreateFrame("Frame", nil, frame)
    mark:EnableMouse(false)
    mark:SetPoint("TOPLEFT", frame, "TOPLEFT", -style.outset, style.outset)
    mark:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", style.outset, -style.outset)
    local texture = mark:CreateTexture(nil, "BACKGROUND")
    mark.plate = texture
    texture:SetAllPoints()
    texture:SetTexture(xiv.MEDIA .. "Textures\\" .. style.file)
    if texture.SetTextureSliceMargins then
        texture:SetTextureSliceMargins(style.margin, style.margin, style.margin, style.margin)
    end
    mark:Hide()
    return mark
end

function party.newMark(frame, kind)
    local mark = overlay(frame, party.STYLES[kind])
    mark:SetFrameLevel(math.max(0, frame:GetFrameLevel() - 1))
    return mark
end

function party.prepare(tile)
    local marks = {}
    for _, kind in ipairs(party.KINDS) do
        marks[kind] = party.newMark(tile, kind)
    end
    party.marks[tile] = marks
end

-- The compact gauge has two units of horizontal and three of vertical
-- padding. Use that space for the D-pad selection, even with no row gap.
-- A wider dark stroke behind it separates the color from a matching fill.
local function makeOutline(mark, tile, kind, keyline)
    local parts = {}
    local function edge(first, last, x1, y1, x2, y2, width, height)
        local t = mark:CreateTexture(nil, keyline and "ARTWORK" or "OVERLAY")
        t:SetPoint(first, tile, first, x1, y1)
        t:SetPoint(last, tile, last, x2, y2)
        if width then t:SetWidth(width) else t:SetHeight(height) end
        if keyline then xiv.Theme.solid(t, 0.02, 0.025, 0.035, 1) end
        parts[#parts + 1] = t
    end
    local hard = kind == "hard"
    local x, y = hard and 0 or 2, hard and 0 or 3
    local w = hard and 1 or (keyline and 4 or 3)
    edge("TOPLEFT", "TOPRIGHT", -x, y, x, y, nil, w)
    edge("BOTTOMLEFT", "BOTTOMRIGHT", -x, -y, x, -y, nil, w)
    edge("TOPLEFT", "BOTTOMLEFT", -x, 0, -x, 0, w)
    edge("TOPRIGHT", "BOTTOMRIGHT", x, 0, x, 0, w)
    if kind == "both" then
        -- Inset the hard target stripe so it also fits edge-aligned tiles.
        local pad = keyline and 1 or 2
        edge("TOPLEFT", "BOTTOMLEFT", pad, -pad, pad, pad, keyline and 5 or 3)
    end
    return parts
end

function party.restyle(tile, modern)
    -- The compact row paints its gauges and shields above the tile.
    -- Raise the outline above those frames, outside the body's range fade.
    -- Starlight's plate has a filled center and stays behind the row.
    local level = math.max(0, tile:GetFrameLevel() + (modern and 16 or -1))
    local r, g, b = xiv.Theme.accent("party")
    local sr, sg, sb = 1, 0.79, 0.18
    local tint = xiv.setting("softColor")
    if tint == "accent" then
        sr, sg, sb = r, g, b
        r, g, b = 1, 1, 1
    elseif tint == "white" then
        sr, sg, sb = 1, 1, 1
    end
    for kind, mark in pairs(party.marks[tile]) do
        if mark:GetFrameLevel() ~= level then mark:SetFrameLevel(level) end
        mark.plate:SetShown(not modern)
        if modern then
            mark.outline = mark.outline or makeOutline(mark, tile, kind)
            if kind ~= "hard" and not mark.keyline then
                mark.keyline = makeOutline(mark, tile, kind, true)
            end
        else
            -- The Starlight artwork already contains the gold/teal pair.
            -- Remove its baked hue before tinting the beveled selection.
            local hard = kind == "hard"
            local recolor = tint == "accent" or (not hard and tint == "white")
            mark.plate:SetDesaturated(recolor)
            if recolor and not hard then
                mark.plate:SetVertexColor(sr, sg, sb)
            else
                mark.plate:SetVertexColor(1, 1, 1)
            end
        end
        if mark.keyline then
            for _, t in ipairs(mark.keyline) do t:SetShown(modern) end
        end
        for i, t in ipairs(mark.outline or {}) do
            t:SetShown(modern)
            if modern then
                if kind == "hard" or i == 5 then
                    xiv.Theme.solid(t, r, g, b, 1)
                else
                    xiv.Theme.solid(t, sr, sg, sb, 1)
                end
            end
        end
    end
end

local function kindFor(isHard, isSoft)
    if isHard and isSoft then
        return "both"
    end
    if isHard then
        return "hard"
    end
    if isSoft then
        return "soft"
    end
    return nil
end


function party.update()
    local list = party.samples or party.own
    if not list then return end
    local nav = xiv.PartyNav
    local on = xiv.setting("partyTarget") and nav and not IsInRaid()
    local pick = on and nav.pick() or nil
    local sample = on and nav.pickSample() or nil
    for _, entry in ipairs(list) do
        local unit = entry.unit
        local hard = on and unit and xiv.ask(UnitIsUnit, unit, "target") == true
        -- The soft outline must always mean the next heal is routed here.
        -- The game's separate facing-based softfriend is not a D-pad pick.
        local soft = (pick and unit == pick) or (sample and entry.sample == sample)
        local wanted = kindFor(hard, soft)
        for kind, mark in pairs(party.marks[entry.frame]) do
            mark:SetShown(kind == wanted)
        end
    end
end

xiv.on("PLAYER_TARGET_CHANGED", party.update)
xiv.on("GROUP_ROSTER_UPDATE", party.update)
