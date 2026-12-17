local _, xiv = ...

local glowText = {}
xiv.GlowText = glowText

glowText.DIRS = {
    { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 },
    { 0.7071, 0.7071 }, { -0.7071, 0.7071 }, { 0.7071, -0.7071 }, { -0.7071, -0.7071 },
}

glowText.all = {}

local A = xiv.Appearance

local function face(fs, path, size, role)
    A.face(fs, path, size, role)
    fs:SetShadowOffset(0, 0)
    fs:SetWordWrap(false)
end

function glowText.new(owner, path, size, rings, role)
    local text = { rings = {} }
    local fs = owner:CreateFontString(nil, "OVERLAY")
    face(fs, path, size, role)
    text.fs = fs
    for k, spec in ipairs(rings) do
        local copies = {}
        for i, dir in ipairs(glowText.DIRS) do
            local copy = owner:CreateFontString(nil, "ARTWORK", nil, k)
            face(copy, path, size, role)
            copy:SetPoint("CENTER", fs, "CENTER", dir[1] * spec.r, dir[2] * spec.r)
            copies[i] = copy
        end
        text.rings[k] = { copies = copies, key = spec.key, a = spec.a }
    end
    glowText.all[#glowText.all + 1] = text
    return text
end

function glowText.set(text, value)
    text.fs:SetText(value)
    for _, ring in ipairs(text.rings) do
        for _, copy in ipairs(ring.copies) do
            copy:SetText(value)
        end
    end
end

function glowText.format(text, format, value)
    text.fs:SetFormattedText(format, value)
    for _, ring in ipairs(text.rings) do
        for _, copy in ipairs(ring.copies) do
            copy:SetFormattedText(format, value)
        end
    end
end

function glowText.resize(text, path, size, role)
    A.face(text.fs, path, size, role)
    for _, ring in ipairs(text.rings) do
        for _, copy in ipairs(ring.copies) do
            A.face(copy, path, size, role)
        end
    end
end

function glowText.wrap(text, width, spacing, justify)
    local function set(fs)
        fs:SetWidth(width)
        fs:SetWordWrap(true)
        fs:SetSpacing(spacing)
        fs:SetJustifyH(justify)
        fs:SetJustifyV("TOP")
    end
    set(text.fs)
    for _, ring in ipairs(text.rings) do
        for _, copy in ipairs(ring.copies) do
            set(copy)
        end
    end
end

function glowText.paint(text, palette, alpha)
    alpha = alpha or 1
    text.palette = palette
    text.alpha = alpha
    local core = palette.core
    text.fs:SetTextColor(core[1], core[2], core[3], alpha)
    for _, ring in ipairs(text.rings) do
        local c = palette[ring.key]
        local glow = A.glowAlpha(ring.a) * alpha
        for _, copy in ipairs(ring.copies) do
            copy:SetTextColor(c[1], c[2], c[3], glow)
        end
    end
end

function glowText.show(text, on)
    text.fs:SetShown(on)
    for _, ring in ipairs(text.rings) do
        for _, copy in ipairs(ring.copies) do
            copy:SetShown(on)
        end
    end
end

local function repaint()
    for _, text in ipairs(glowText.all) do
        if text.palette then
            glowText.paint(text, text.palette, text.alpha)
        end
    end
end

A.watch(repaint)
