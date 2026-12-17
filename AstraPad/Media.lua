local _, app = ...

-- Both legacy timer presets now use the client's own localized typefaces.
app.TIMER_FONTS = { fixed = app.FONT_BODY, proportional = app.FONT_NUMBER }

-- Honor built-in font choices from older profiles. Ignore file paths to
-- removed media without changing the saved value or trying to load a file.
local native = {
    [app.FONT_BODY] = true, [app.FONT_NUMBER] = true,
    ["Fonts\\FRIZQT__.TTF"] = true, ["Fonts\\ARIALN.TTF"] = true,
    ["Fonts\\MORPHEUS.TTF"] = true, ["Fonts\\SKURRI.TTF"] = true,
}

function app.fontOverride(key)
    local path = app.setting(key)
    if native[path] then return path end
end
