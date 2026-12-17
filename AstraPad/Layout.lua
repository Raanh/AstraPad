local _, xiv = ...

local layout = {}
xiv.Layout = layout

layout.SCREEN = 1080
layout.CLEAR_GAP = 12
layout.VERSION = 3
layout.POINTS = {
    { value = "TOPLEFT", label = "Top left" },
    { value = "TOP", label = "Top" },
    { value = "TOPRIGHT", label = "Top right" },
    { value = "LEFT", label = "Left" },
    { value = "CENTER", label = "Center" },
    { value = "RIGHT", label = "Right" },
    { value = "BOTTOMLEFT", label = "Bottom left" },
    { value = "BOTTOM", label = "Bottom" },
    { value = "BOTTOMRIGHT", label = "Bottom right" },
}
layout.SIDES = {
    TOPLEFT = { -1, 1 }, TOP = { 0, 1 }, TOPRIGHT = { 1, 1 },
    LEFT = { -1, 0 }, CENTER = { 0, 0 }, RIGHT = { 1, 0 },
    BOTTOMLEFT = { -1, -1 }, BOTTOM = { 0, -1 }, BOTTOMRIGHT = { 1, -1 },
}
layout.AT_SIDES = {}
for point, side in pairs(layout.SIDES) do
    layout.AT_SIDES[side[1]] = layout.AT_SIDES[side[1]] or {}
    layout.AT_SIDES[side[1]][side[2]] = point
end
layout.frames = {}

function layout.unit()
    return UIParent:GetHeight() / layout.SCREEN
end

function layout.width()
    return UIParent:GetWidth() / layout.unit()
end

function layout.scale(prefix)
    local k = layout.unit() * xiv.setting(prefix .. "Scale") / 100
    assert(k > 0)
    return k
end

function layout.anchor(frame, prefix, k)
    local unit = layout.unit()
    local point = xiv.setting(prefix .. "At")
    frame:ClearAllPoints()
    frame:SetPoint(point, UIParent, point, xiv.setting(prefix .. "X") * unit / k, xiv.setting(prefix .. "Y") * unit / k)
end

function layout.place(frame, prefix)
    local k = layout.scale(prefix)
    frame:SetScale(k)
    layout.anchor(frame, prefix, k)
    return k
end

function layout.span(point, axis, step)
    local side = layout.SIDES[point][axis]
    local size = axis == 1 and layout.width() or layout.SCREEN
    if side == 0 then
        local half = math.floor(size / 2 / step) * step
        return -half, half
    end
    local full = math.floor(size / step) * step
    if side < 0 then
        return 0, full
    end
    return -full, 0
end

function layout.range(prefix, axis, step)
    return function()
        return layout.span(xiv.setting(prefix .. "At"), axis, step)
    end
end

function layout.fixed(point, axis, step)
    return function()
        return layout.span(point, axis, step)
    end
end

function layout.add(prefix, frame)
    layout.frames[prefix] = frame
end

function layout.clearOf(frame, prefix, obstacle)
    if not obstacle:IsVisible() then
        return
    end
    local scale = UIParent:GetEffectiveScale()
    local k = frame:GetEffectiveScale() / scale
    local left, bottom, width, height = frame:GetRect()

    local o = obstacle:GetEffectiveScale() / scale
    local oLeft, oBottom, oWidth, oHeight = obstacle:GetRect()

    local across = math.min((left + width) * k, (oLeft + oWidth) * o) - math.max(left * k, oLeft * o)
    local top = (bottom + height) * k
    if across <= 0 or top <= oBottom * o or bottom * k >= (oBottom + oHeight) * o then
        return
    end

    local unit = layout.unit()
    local drop = top - oBottom * o + layout.CLEAR_GAP * unit
    local point = xiv.setting(prefix .. "At")
    frame:SetPoint(point, UIParent, point, xiv.setting(prefix .. "X") * unit / k, (xiv.setting(prefix .. "Y") * unit - drop) / k)
end

local function pointOf(left, bottom, width, height, point)
    local side = layout.SIDES[point]
    return left + width * (side[1] + 1) / 2, bottom + height * (side[2] + 1) / 2
end

local function third(fraction)
    if fraction < 1 / 3 then
        return -1
    end
    if fraction > 2 / 3 then
        return 1
    end
    return 0
end

function layout.nearest(frame)
    local k = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local left, bottom, width, height = frame:GetRect()
    local x = (left + width / 2) * k / UIParent:GetWidth()
    local y = (bottom + height / 2) * k / UIParent:GetHeight()
    return layout.AT_SIDES[third(x)][third(y)]
end

function layout.reanchor(prefix)
    local frame = layout.frames[prefix]
    local point = xiv.setting(prefix .. "At")
    local left, bottom, width, height = frame:GetRect()
    if left == nil then
        xiv.store(prefix .. "X", 0)
        xiv.store(prefix .. "Y", 0)
        return
    end

    local k = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local fx, fy = pointOf(left * k, bottom * k, width * k, height * k, point)
    local sx, sy = pointOf(0, 0, UIParent:GetWidth(), UIParent:GetHeight(), point)
    local unit = layout.unit()
    xiv.store(prefix .. "X", (fx - sx) / unit)
    xiv.store(prefix .. "Y", (fy - sy) / unit)
end

