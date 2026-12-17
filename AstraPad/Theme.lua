-- Optional integration. EUI's third-party GetStyle describes window backdrops,
-- while RenderedLook identifies the four suite styles actually on screen.
local name, app = ...
local theme = {}
app.Theme = theme

local looks = {
    ellesmere = { title="EllesmereUI Style", accent={.047,.824,.616}, edge={.19,.24,.28}, bg={.04,.055,.07,.99} },
    forever = { title="WoW Forever", accent={1,.80,.41}, edge={.64,.45,.25}, bg={.085,.071,.061,.99} },
    blizzard = { title="Blizzard Style", accent={.48,.81,1}, edge={.41,.51,.60}, bg={.048,.078,.115,.99} },
    classic = { title="Classic WoW UI", accent={1,.82,.22}, edge={.64,.59,.48}, bg={.058,.048,.036,.99} },
}
local barKey, partyKey = "ellesmere", "ellesmere"
local skin, accent, panelColor, font
local fontProbe

local function known(key)
    if key == "eui" then return "ellesmere" end
    if looks[key] then return key end
end

local function moduleLook(eui, module, prefix)
    local ns = eui._ModuleNS and eui._ModuleNS[module]
    if not ns then return end
    local key = app.ask(ns[prefix.."_Style"])
    if key == "blizzard" and app.ask(ns[prefix.."_Forever"]) then return "forever" end
    return known(key)
end

local function detect()
    local eui = rawget(_G, "EllesmereUI")
    if type(eui) ~= "table" then return "ellesmere", "ellesmere", false end
    local look = app.ask(eui.RenderedLook)
    local shared = known(look)
    if shared then return shared, shared, true end
    -- false means mixed surfaces. Some modules can also be disabled entirely.
    -- Use the rendered module keys first, then the active profile's window look.
    local profile = app.ask(eui.GetActiveProfileData)
    local window = known(app.ask(eui.ProfileWindowSkinLook, profile))
    local bars = moduleLook(eui, "EllesmereUIActionBars", "AB")
    local party = moduleLook(eui, "EllesmereUIRaidFrames", "RF")
        or moduleLook(eui, "EllesmereUIUnitFrames", "UF")
    local fallback = window or bars or party or "ellesmere"
    return bars or fallback, party or fallback, (window or bars or party) ~= nil
end

function theme.modern()
    return app.setting("style") ~= "xiv"
end

function theme.skinKey(surface)
    return surface == "party" and partyKey or barKey
end

function theme.title(surface)
    if not theme.modern() then return "Starlight" end
    if not theme.detected and not theme.linked then return "AstraPad" end
    return looks[theme.skinKey(surface)].title
end

function theme.summary()
    if not theme.modern() then return "Starlight" end
    if barKey ~= partyKey then return "Mixed  /  "..theme.title() end
    return theme.title()
end

function theme.accent(surface)
    local key = theme.skinKey(surface)
    return unpack(key == "ellesmere" and accent or looks[key].accent)
end

function theme.edge(surface)
    return unpack(looks[theme.skinKey(surface)].edge)
end

function theme.background(surface)
    local key = theme.skinKey(surface)
    return unpack(key == "ellesmere" and panelColor or looks[key].bg)
end

function theme.font(fallback)
    if not theme.modern() then return fallback or app.FONT_BODY end
    return font or app.FONT_BODY or fallback
end

function theme.solid(texture, r, g, b, a)
    texture:SetColorTexture(r, g, b, a or 1)
end

-- Painted on AstraPad-owned frames only. Reuse the same regions on every
-- refresh, including when a hidden editor popup becomes visible again.
function theme.panel(frame, highlighted, surface)
    local layers = frame.astraPanel
    if not layers then
        layers = {}
        frame.astraPanel = layers
        for i = 1, 3 do layers[i] = frame:CreateTexture(nil, "BACKGROUND", nil, i-6) end
    end
    local key = theme.skinKey(surface)
    local inset = key == "ellesmere" and 1 or 2
    for i, t in ipairs(layers) do
        local pad = i == 1 and 0 or i == 2 and inset or inset+1
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", frame, "TOPLEFT", pad, -pad)
        t:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -pad, pad)
    end
    local r,g,b = theme.edge(surface)
    if highlighted then r,g,b = theme.accent(surface) end
    layers[1]:SetColorTexture(r,g,b,1)
    layers[2]:SetColorTexture(.015,.02,.025,.97)
    local br,bg,bb,ba = theme.background(surface)
    local lift = highlighted and .22 or 0
    layers[3]:SetColorTexture(br+r*lift,bg+g*lift,bb+b*lift,ba)
end

local function color(fn)
    if type(fn) ~= "function" then return end
    local ok,r,g,b,a = pcall(fn)
    if ok and type(r)=="number" and type(g)=="number" and type(b)=="number" then
        return {r,g,b,type(a)=="number" and a or nil}
    end
end

local function readTheme()
    barKey, partyKey, theme.detected = detect()
    font, accent, panelColor, theme.linked = nil, nil, nil, false
    if not skin or (skin.IsEnabled and not app.ask(skin.IsEnabled)) then return end
    local path = app.ask(skin.GetFont)
    -- Check a skin's optional font once per theme refresh. An unavailable
    -- font must never leave the first hotbar or editor without labels.
    if type(path) == "string" and path ~= "" then
        fontProbe = fontProbe or CreateFont("AstraPadSkinFontProbe")
        if app.ask(fontProbe.SetFont, fontProbe, path, 12, "") then font = path end
    end
    accent = color(skin.GetAccentColor)
    if accent then accent[4] = nil end
    panelColor = color(skin.GetPanelColor)
    if panelColor then panelColor[4] = panelColor[4] or .99 end
    theme.linked = true
end

function theme.refresh(source)
    if InCombatLockdown() then
        theme.pending = true
        return
    end
    theme.pending = nil
    readTheme()
    if not app.active then return end
    local view, list = app.CrossbarView, app.PartyList
    if view and view.root then (view.restyle or view.refresh)() end
    if app.CrossbarEdit and app.CrossbarEdit.restyle then app.CrossbarEdit.restyle() end
    if list and (list.live or list.testing) then (list.restyle or list.layout)() end
    if app.Options and app.Options.open and source ~= app.Options then app.OptionsView.draw() end
end

local function registered(api)
    if type(api) ~= "table" then return end
    skin = api
    if type(api.OnLooksChanged) == "function" then
        pcall(api.OnLooksChanged, theme.refresh)
    end
    theme.refresh()
end

local function connect()
    local eui = rawget(_G, "EllesmereUI")
    if not theme.requested and eui and type(eui.RegisterSkin) == "function" then
        theme.requested = pcall(eui.RegisterSkin, name, registered)
    end
end

app.onLoad(function()
    connect()
    readTheme()
end)
app.on("ADDON_LOADED", function(_, addon)
    if addon == "EllesmereUI" or addon == "EllesmereUIBlizzardSkin" then
        connect()
        theme.refresh()
    end
end)
function theme.checkLook()
    local bar, party, active = detect()
    if bar ~= barKey or party ~= partyKey or active ~= theme.detected then theme.refresh() end
end
app.on("PLAYER_ENTERING_WORLD", theme.checkLook)
app.on("PLAYER_REGEN_ENABLED", function()
    if theme.pending then theme.refresh() end
end)
