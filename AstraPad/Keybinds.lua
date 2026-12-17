local _, xiv = ...

local keybinds = {}
xiv.Keybinds = keybinds

keybinds.LAYER_MOD = "PADLSHOULDER"
keybinds.ENEMY = { test = "harm,nodead", soft = "softenemy" }
keybinds.FRIEND = { test = "help", soft = "softfriend" }
keybinds.CYCLES = {
    ["/targetenemy"] = keybinds.ENEMY,
    ["/targetenemyplayer"] = keybinds.ENEMY,
    ["/targetfriend"] = keybinds.FRIEND,
    ["/targetfriendplayer"] = keybinds.FRIEND,
}
function keybinds.cycle(text)
    local command, back = string.match(text, "^(/%a+)(.*)$")
    local kind = keybinds.CYCLES[command]
    if not kind or not xiv.setting("targetSmart") then
        return text
    end

    local own = "[" .. kind.test .. "]"
    local mouse = "[@mouseover," .. kind.test .. "]"
    local soft = "[@" .. kind.soft .. "," .. kind.test .. "]"

    return command .. " " .. own .. back .. "\n/stopmacro " .. own
        .. "\n/target " .. mouse .. "\n/stopmacro " .. mouse
        .. "\n/target " .. soft .. "\n/stopmacro " .. soft
        .. "\n" .. text
end

function keybinds.layerOn()
    return xiv.setting("xhbSetChange") and xiv.Pad.SET_KEY == xiv.Controls.R1
end

-- WoW normally enters its HUD modifier only after receiving both shoulders.
-- R1 belongs to our picker, so route the chord to the named shortcut buttons
-- directly. The secure handler binds hardware input without calling the
-- game's focus, targeting or bag handlers from addon Lua.
local shortcuts = {
    { "PAD2", "faceRightButton", "OPENALLBAGS" },
    { "PADDUP", "dpadTopButton", "TOGGLEQUESTLOG" },
    { "PADDDOWN", "dpadBottomButton" },
    { "PADDLEFT", "dpadLeftButton" },
    { "PADDRIGHT", "dpadRightButton" },
    -- X opens the compact map with its quest list, even when WoW's
    -- shortcut bar has a named sheath button in that position.
    { "PAD3", nil, "TOGGLEQUESTLOG" },
    { "PAD4", "faceTopButton" },
    { "PAD1", "faceBottomButton" },
}

function keybinds.configureShortcuts(header)
    local frame = rawget(_G, "GamepadMainActionBarFrame")
    local unit = frame and frame.PageUnit
    local bar = unit and unit.actionBars and unit.actionBars.shortcutsBar
    -- If WoW received L1 first, mark that modifier used before the zoom
    -- gesture. Like XIV Forever, send only a release to the shortcut. Its
    -- handler consumes the modifier on either edge and pages on down only.
    local left = bar and bar.dpadLeftButton
    local release = left and left.GetName and left:GetName()
    header:SetAttribute("xiv-consume", release and ("/click "..release.." LeftButton 0") or nil)
    local n = 0
    for _, entry in ipairs(shortcuts) do
        local button = entry[2] and bar and bar[entry[2]]
        local name = button and button.GetName and button:GetName()
        -- With no matching game button or binding, consume the key instead
        -- of casting a bare action or changing the selected ally.
        local command = not name and entry[3] or nil
        for _, key in ipairs(xiv.Pad.variants(entry[1])) do
            n = n + 1
            header:SetAttribute("xiv-layer-key-" .. n, key)
            header:SetAttribute("xiv-layer-cmd-" .. n, command)
            header:SetAttribute("xiv-layer-click-" .. n, name or "AstraPadShortcutIdle")
        end
    end
    header:SetAttribute("xiv-nlayer", n)
end

function keybinds.prepare(action)
    if action.macro then
        local name = xiv.Controls.doerName(action)
        local button = rawget(_G, name)
        if not button then
            button = CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate")
            button:RegisterForClicks("AnyDown")
            button:SetAttribute("useOnKeyDown", true)
            button:SetAttribute("type", "macro")
        end
        button:SetAttribute("macrotext", xiv.Actions.macroText(action))
    end
    return xiv.Controls.route(action)
end
