local _, xiv = ...

local jobIcons = {}
xiv.JobIcons = jobIcons

-- The last column of PartyDetails holds two 64px plates. Class art,
-- portraits and player models always come from the client.
jobIcons.ATLAS = xiv.MEDIA .. "Textures\\PartyDetails"
jobIcons.WOW = "Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes"
jobIcons.ART_INSET = 7 / 64
local ring = { file = jobIcons.ATLAS, coords = { 192 / 256, 1, 0, 0.5 } }
local icons = {}

local function classIcon(token, framed)
    local key = framed and "framed" .. token or token
    if icons[key] then return icons[key] end
    local t = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[token]
    if not t then return nil end
    if framed then
        local x, y = (t[2] - t[1]) * 0.08, (t[4] - t[3]) * 0.08
        local crop = { t[1] + x, t[2] - x, t[3] + y, t[4] - y }
        icons[key] = { file = ring.file, coords = ring.coords, art = { file = jobIcons.WOW, coords = crop } }
    else
        icons[key] = { file = jobIcons.WOW, coords = t }
    end
    return icons[key]
end

function jobIcons.of(class)
    if not class then return nil end
    local style = xiv.setting("classIcons")
    if style == "custom" then
        -- Preserve native class overrides. Retired job IDs and old style
        -- names fall through to the unit's own framed class icon.
        local value = xiv.setting("classIcon" .. class)
        if type(value) == "string" then
            local token = value:match("^framed(%u+)$") or value:match("^(%u+)$")
            local custom = token and classIcon(token, token ~= value)
            if custom then return custom end
        end
    end
    return classIcon(class, style ~= "wow")
end

local function loadModel(model)
    model:SetUnit(model.unit, false)
    model:SetPortraitZoom(1)
end

local function newModel(parent, slot, layer)
    local model = CreateFrame("PlayerModel", nil, parent)
    model:SetScript("OnShow", loadModel)
    model:SetFrameLevel(parent:GetFrameLevel() + 1)
    model:SetAllPoints(slot.art)
    model:Hide()
    model.back = model:CreateTexture(nil, "BACKGROUND")
    model.back:SetAllPoints(model)
    local cover = CreateFrame("Frame", nil, model)
    cover:SetFrameLevel(model:GetFrameLevel() + 1)
    cover:SetAllPoints(slot)
    local frame = cover:CreateTexture(nil, layer)
    frame:SetAllPoints(cover)
    frame:SetTexture(ring.file)
    frame:SetTexCoord(ring.coords[1], ring.coords[2], ring.coords[3], ring.coords[4])
    return model
end

function jobIcons.new(parent, layer, size, models)
    local slot = parent:CreateTexture(nil, layer, nil, 1)
    slot:SetSize(size, size)
    local art = parent:CreateTexture(nil, layer, nil, 0)
    local inset = size * jobIcons.ART_INSET
    art:SetPoint("TOPLEFT", slot, "TOPLEFT", inset, -inset)
    art:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -inset, inset)
    art:Hide()
    slot.art = art
    slot.drawn = "icon"
    if models then
        slot.model = newModel(parent, slot, layer)
    end
    return slot
end

local function paintIcon(slot, icon)
    slot:SetTexture(icon.file)
    local t = icon.coords
    slot:SetTexCoord(t[1], t[2], t[3], t[4])
end

local roleColors = {
    TANK = { 0.08, 0.23, 0.44 }, HEALER = { 0.03, 0.33, 0.27 }, DAMAGER = { 0.43, 0.12, 0.13 },
}

local function paintBack(back, unit, class)
    local style = xiv.setting("portraitBack")
    if style == "black" then
        back:SetColorTexture(0, 0, 0)
        return
    end
    if style == "class" then
        local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
        if color then
            back:SetColorTexture(color.r * 0.5, color.g * 0.5, color.b * 0.5)
            return
        end
    end
    local tint = roleColors[xiv.ask(UnitGroupRolesAssigned, unit)]
    if tint then
        back:SetColorTexture(tint[1], tint[2], tint[3])
    else
        back:SetColorTexture(0.04, 0.08, 0.14)
    end
end

local function paintPortrait(slot, unit, class, picture)
    if not xiv.ask(UnitIsVisible, unit) then
        return false
    end
    if picture == "model" then
        assert(slot.model)
        paintBack(slot.model.back, unit, class)
        slot.model.unit = unit
        if slot.model:IsVisible() then
            loadModel(slot.model)
        end
        slot.drawn = "model"
        return true
    end
    paintIcon(slot, ring)
    SetPortraitTexture(slot.art, unit, true)
    slot.art:SetTexCoord(0, 1, 0, 1)
    slot.drawn = "art"
    return true
end

function jobIcons.paint(slot, icon, unit, class, picture)
    if unit and picture ~= "icon" and paintPortrait(slot, unit, class, picture) then
        return
    end
    paintIcon(slot, icon)
    local art = icon.art
    slot.drawn = art and "art" or "icon"
    if art then
        local a = art.coords
        slot.art:SetTexture(art.file)
        slot.art:SetTexCoord(a[1], a[2], a[3], a[4])
    end
end

function jobIcons.show(slot, shown)
    local drawn = slot.drawn
    slot:SetShown(shown and drawn ~= "model")
    slot.art:SetShown(shown and drawn == "art")
    if slot.model then
        slot.model:SetShown(shown and drawn == "model")
    end
end

function jobIcons.desaturate(slot, dim)
    slot:SetDesaturated(dim)
    slot.art:SetDesaturated(dim)
    if slot.model then
        slot.model:SetDesaturation(dim and 1 or 0)
    end
end
