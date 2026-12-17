local _, xiv = ...

local appearance = {}
xiv.Appearance = appearance

appearance.DEFAULT = "xiv"
appearance.TEXT = "text"
appearance.NUMBER = "number"
appearance.FONT_KEYS = { text = "textFont", number = "numberFont" }
appearance.EDGE_FLAGS = { outline = "OUTLINE", thick = "THICKOUTLINE", none = "" }
appearance.GRAY = { 0.299, 0.587, 0.114 }
appearance.CLASS_CORE = 0.55
appearance.CLASS_EDGE = 0.4
appearance.PALETTE = {
    { "White", "ffffff" }, { "Silver", "c7c7cc" }, { "Grey", "99999e" }, { "Slate", "666670" },
    { "Red", "e64545" }, { "Crimson", "b3243a" }, { "Coral", "ff7f66" }, { "Orange", "ff9933" },
    { "Amber", "ffb833" }, { "Gold", "ffcc33" }, { "Yellow", "f2e64d" }, { "Lime", "a6e64d" },
    { "Green", "66e673" }, { "Jade", "33b380" }, { "Teal", "4cc7eb" }, { "Sky", "66b3ff" },
    { "Blue", "3366e6" }, { "Indigo", "6659e6" }, { "Violet", "9959e6" }, { "Purple", "b34dcc" },
    { "Magenta", "e64db3" }, { "Pink", "ff8cbf" }, { "Tan", "d9b380" }, { "Brown", "a6734d" },
}
appearance.texts = setmetatable({}, { __mode = "k" })
appearance.watchers = {}
appearance.pending = false

function appearance.scaled(size)
    return size * xiv.setting("textScale") / 100
end

local function sized(spec, size)
    if spec.steady then
        return size
    end
    return appearance.scaled(size)
end

local function setFont(fs, spec, path)
    local edge = spec.edge or xiv.setting("textEdge")
    local flags = edge == appearance.DEFAULT and spec.flags or appearance.EDGE_FLAGS[edge]
    return fs:SetFont(path, sized(spec, spec.size), flags) ~= false
end

local function applyFont(fs, spec)
    local override = xiv.fontOverride(appearance.FONT_KEYS[spec.role])
    if override and setFont(fs, spec, override) then return end
    if not setFont(fs, spec, spec.path) then
        setFont(fs, spec, xiv.FONT_BODY)
    end
end

local function applyPlace(fs, spec)
    local at = spec.at
    fs:ClearAllPoints()
    local rise = at.cap * (sized(spec, spec.size) - sized(spec, at.against))
    fs:SetPoint(at.point, at.relative, at.relativePoint, at.x, at.y + rise)
end

function appearance.face(fs, path, size, role, flags, steady, edge)
    local spec = appearance.texts[fs]
    local at = spec and spec.at
    spec = { path = path, size = size, role = role or appearance.TEXT, flags = flags or "", at = at, steady = steady,
        edge = edge }
    appearance.texts[fs] = spec
    applyFont(fs, spec)
    if at then
        applyPlace(fs, spec)
    end
end

function appearance.place(fs, point, relative, relativePoint, x, y, cap, against)
    local spec = appearance.texts[fs]
    assert(spec, "place a text after giving it a face")
    spec.at = { point = point, relative = relative, relativePoint = relativePoint, x = x, y = y, cap = cap,
        against = against or 0 }
    applyPlace(fs, spec)
end

function appearance.glowAlpha(alpha)
    if xiv.setting("textEdge") == appearance.DEFAULT then
        return alpha
    end
    return 0
end

function appearance.soften(color)
    local amount = xiv.setting("colorSoftness") / 100
    local bright = xiv.setting("colorBrightness") / 100
    local G = appearance.GRAY
    local gray = color[1] * G[1] + color[2] * G[2] + color[3] * G[3]
    return (color[1] + (gray - color[1]) * amount) * bright, (color[2] + (gray - color[2]) * amount) * bright,
        (color[3] + (gray - color[3]) * amount) * bright
end

function appearance.classTints(class)
    local color = RAID_CLASS_COLORS[class]
    local r, g, b = appearance.soften({ color.r, color.g, color.b })
    local w, e = appearance.CLASS_CORE, appearance.CLASS_EDGE
    return { r + (1 - r) * w, g + (1 - g) * w, b + (1 - b) * w }, { r * e, g * e, b * e }, { r, g, b }
end

function appearance.color(hex)
    local channel = function(at)
        return tonumber(hex:sub(at, at + 1), 16) / 255
    end
    return { channel(1), channel(3), channel(5) }
end

local function paletteValues()
    local values = {}
    for i, pair in ipairs(appearance.PALETTE) do
        values[i] = { value = pair[2], label = pair[1], swatch = appearance.color(pair[2]) }
    end
    return values
end

appearance.palette = paletteValues()

function appearance.colors()
    return appearance.palette
end

function appearance.watch(fn)
    appearance.watchers[#appearance.watchers + 1] = fn
end

function appearance.refresh()
    if InCombatLockdown() then
        appearance.pending = true
        return
    end
    appearance.pending = false
    for fs, spec in pairs(appearance.texts) do
        applyFont(fs, spec)
        if spec.at then
            applyPlace(fs, spec)
        end
    end
    for _, fn in ipairs(appearance.watchers) do
        fn()
    end
end

xiv.on("PLAYER_REGEN_ENABLED", function()
    if appearance.pending then
        appearance.refresh()
    end
end)
