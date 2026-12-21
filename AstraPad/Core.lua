local addonName, xiv = ...
AstraPad = xiv

xiv.NAME = addonName
xiv.VERSION = "1.0.1"
xiv.ICON = "Interface\\AddOns\\" .. addonName .. "\\Icon"
xiv.MEDIA = "Interface\\AddOns\\" .. addonName .. "\\Media\\"
xiv.ICON_CROP = 4 / 64
-- Resolve fonts from the active client locale. No font files travel with the addon.
xiv.FONT_BODY = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
xiv.FONT_NUMBER = UNIT_NAME_FONT or xiv.FONT_BODY

-- Preserve the 0.2.x settings keys, including the alternate style ID "xiv".
-- Switching artwork must never reassign action slots or reset a character's layout.
xiv.DEFAULTS = {
    style = "modern",
    menuScale = 65,
    minimapButton = true,
    minimapAngle = 155,
    partyFill = "class",
    softColor = "gold",
    partyTarget = true,
    classIcons = "framed",
    partyPortrait = "icon",
    portraitBack = "role",
    crossbar = true,
    xhbActivation = "hold",
    xhbWX = true,
    xhbWX8 = true,
    xhbWXOnce = false,
    xhbWXSeparate = false,
    xhbTapTicks = 3,
    xhbWXL = "2L",
    xhbWXR = "2R",
    xhbLR = true,
    xhbLRBar = "X1",
    xhbRLBar = "X2",
    xhbSetChange = true,
    xhbTargetCycle = true,
    xhbAutoAttack = false,
    xhbAttackHold = true,
    xhbRankUp = false,
    xhbAutoPlace = false,
    xhbForms = true,
    xhbStealthSet = 0,
    xhbForm1 = 5,
    xhbForm2 = 6,
    xhbForm3 = 7,
    xhbForm4 = 8,
    xhbShowTop = true,
    xhbClassWheels = true,
    xhbDoubleLayout = "line",
    xhbXrossScale = 85,
    xhbXrossSpread = 105,
    xhbLock = false,
    xhbAlways = true,
    xhbGuide = true,
    xhbDuty = true,
    xhbFadeIdle = 25,
    xhbFadeActive = 0,
    xhbFadeInactive = 50,
    xhbSizeActive = 110,
    xhbSizeInactive = 85,
    xhbDisplayType = 1,
    xhbEdit = true,
    xhbPlaceEdit = true,
    xhbAutoSwitch = false,
    xhbSheathedCustom = false,
    xhbSheathedSets = "128",
    xhbDrawnCustom = false,
    xhbDrawnSets = "12",
    xhbCooldownText = true,
    xhbRecastPos = "corner",
    xhbRecastFont = "xiv",
    xhbRecastSize = 100,
    xhbCountFont = "xiv",
    xhbCountSize = 100,
    xhbLabelFont = "xiv",
    xhbLabelSize = 100,
    xhbRecastStyle = "ffxiv",
    xhbMasque = false,
    xhbAt = "BOTTOM",
    xhbX = 0,
    xhbY = 90,
    xhbScale = 100,
    xhbAlpha = 0,
    xhbWXLAt = "BOTTOM",
    xhbWXLX = -280,
    xhbWXLY = 225,
    xhbWXLScale = 100,
    xhbWXLAlpha = 0,
    xhbWXRAt = "BOTTOM",
    xhbWXRX = 280,
    xhbWXRY = 225,
    xhbWXRScale = 100,
    xhbWXRAlpha = 0,
    xhbButton = 40,
    xhbButtonGap = 2,
    xhbDiamondGap = 15,
    xhbSideGap = 21,
    xhbTopSpread = 100,
    xhbTopRise = 7,
    statusExpiring = true,
    statusInfo = "ffxiv",
    statusAt = "TOPRIGHT",
    statusX = -270,
    statusY = -12,
    statusScale = 100,
    statusAlpha = 0,
    statusSplit = "single",
    statusDebuffsAt = "TOPRIGHT",
    statusDebuffsX = -270,
    statusDebuffsY = -62,
    statusDebuffsScale = 100,
    statusDebuffsAlpha = 0,
    statusOtherAt = "TOPRIGHT",
    statusOtherX = -270,
    statusOtherY = -112,
    statusOtherScale = 100,
    statusOtherAlpha = 0,
    statusEdges = "plus",
    statusPerRow = 30,
    statusGap = 5,
    statusLine = 7,
    statusFill = "right",
    statusSort = "time",
    statusZoom = 0,
    statusTimer = true,
    statusTimerAt = "below",
    statusTimerSize = 100,
    statusCountSize = 100,
    statusCountAt = "corner",
    statusCountEdge = "shadow",
    textFont = "xiv",
    numberFont = "xiv",
    textScale = 100,
    textEdge = "xiv",
    colorSoftness = 15,
    colorBrightness = 95,
    statusGloss = 100,
    statusColorWeapon = "4cc7eb",
    statusColorConsumable = "66e673",
    statusColorWorld = "ffcc33",
    statusColorOther = "99999e",
    statusDigits = "proportional",
    eventLog = false,
    targetSmart = true,
    buttonHints = "auto",
    guideMode = "astrapad",
    nav = true,
    navConfirm = false,
    navDpad = "target",
    navTargetSelect = false,
    navKeep = true,
    navPets = false,
    navRaid = false,
    partyList = "ffxiv",
    partyAt = "TOPLEFT",
    partyX = 24,
    partyY = -300,
    partyScale = 100,
    partyAlpha = 0,
    partyShape = "rows",
    partySquareSize = 84,
    partyWidth = 252,
    partyHeight = 40,
    partyOrder = "group",
    partySpacing = 40,
    partyGrow = "down",
    partyHideSolo = true,
    partyColors = "xiv",
    partyHealth = "percent",
    partyPower = "all",
    partyCasts = true,
    partyJob = true,
    partyRange = 55,
    partyStatuses = "all",
    partyBuffFilter = "mine",
    partyDispellable = false,
    partyStatusMax = 5,
    partyStatusSize = 100,
}

xiv.handlers = {}
xiv.loaders = {}

function xiv.db()
    if type(AstraPadDB) ~= "table" then
        AstraPadDB = {}
    end
    return AstraPadDB
end

function xiv.charDB()
    if type(AstraPadCharDB) ~= "table" then
        AstraPadCharDB = {}
    end
    return AstraPadCharDB
end

function xiv.setting(key)
    local value = xiv.db()[key]
    if value == nil then
        return xiv.DEFAULTS[key]
    end
    return value
end

function xiv.store(key, value)
    if value == xiv.DEFAULTS[key] then
        value = nil
    end
    xiv.db()[key] = value
end

function xiv.iconTag(size)
    return "|T" .. xiv.ICON .. ":" .. size .. ":" .. size .. "|t"
end

function xiv.say(text)
    print(xiv.iconTag(16) .. " |cff53f9daAstraPad|r  " .. text)
end

function xiv.isSecret(value)
    if type(issecretvalue) ~= "function" then
        return false
    end
    local ok, secret = pcall(issecretvalue, value)
    return not ok or secret and true or false
end

function xiv.ask(fn, ...)
    if type(fn) ~= "function" then
        return nil
    end
    local ok, value = pcall(fn, ...)
    if not ok or xiv.isSecret(value) then
        return nil
    end
    return value
end

-- Wait until PLAYER_LOGIN to inspect the client's chosen input style. All
-- registrations, including the native editor hook, go through this dispatcher.
function xiv.loaded(name)
    local f = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    return f and f(name)
end

function xiv.gamepad()
    local style = C_InputInterfaceStyle
    local types = Enum and Enum.InputDeviceInterfaceType
    if style and style.GetCurrentStyle and types and types.Gamepad ~= nil then
        return style.GetCurrentStyle() == types.Gamepad
    end
    if InputUtil and InputUtil.IsGamepadUIEnabled then
        return InputUtil.IsGamepadUIEnabled()
    end
    return false
end

function xiv.startupIssue()
    if xiv.loaded("XIVForever") then
        return "Turn off XIV Forever and XIV Forever Menus, then reload."
    end
    for _, name in ipairs({ "GamepadXIV", "ControllerForever", "EasyControllerForever" }) do
        if xiv.loaded(name) then return "Turn off " .. name .. " and reload to avoid a controller conflict." end
    end
    if not xiv.gamepad() then
        return "Enable WoW's Gamepad interface and type /reload."
    end
end

local events = CreateFrame("Frame")
function xiv.on(event, fn)
    local list = xiv.handlers[event]
    if not list then
        if not pcall(events.RegisterEvent, events, event) then
            return false
        end
        list = {}
        xiv.handlers[event] = list
    end
    list[#list + 1] = fn
    return true
end

function xiv.onLoad(fn)
    xiv.loaders[#xiv.loaders + 1] = fn
end

events:SetScript("OnEvent", function(_, event, ...)
    if event == "PLAYER_LOGIN" then
        xiv.blocked = xiv.startupIssue()
        if xiv.blocked then
            xiv.say("Paused. " .. xiv.blocked)
            return
        end
        xiv.active = true
        for _, fn in ipairs(xiv.loaders) do
            securecallfunction(fn)
        end
    end
    if not xiv.active then return end
    local list = xiv.handlers[event]
    if not list then
        return
    end
    for _, fn in ipairs(list) do
        securecallfunction(fn, event, ...)
    end
end)

