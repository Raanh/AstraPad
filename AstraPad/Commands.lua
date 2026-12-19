local _, app = ...
local say = app.say
local bar = app.Crossbar
local view = app.CrossbarView
local party = app.PartyList
local prompt = app.Pad.prompt

local function status()
    app.Theme.checkLook()
    say("v"..app.VERSION.." | Hotbar and editor  "..app.Theme.title().." | Party  "..app.Theme.title("party"))
    say(bar.formsSummary())
    say("Controller labels  "..app.Pad.labelStatus())
    say("Gamepad guide  "..app.Guide.status()..prompt("  |  {PAD1} confirms soft target  ")..(app.setting("navConfirm") and "On" or "Off"))
    if app.ClassWheels then say("Class wheels  "..app.ClassWheels.status) end
    if app.Radial then say(prompt("{PADFORWARD} → {PADRSHOULDER}  /  ")..app.Radial.status) end
    say("Double-tap layout  "..(app.setting("xhbDoubleLayout") == "cross" and "Xross" or "Single line")
        .."  |  Minimap button "..app.Minimap.status())
    say(prompt("Double {PADLTRIGGER} "..app.setting("xhbWXL")..", double {PADRTRIGGER} "..app.setting("xhbWXR")
        ..", {PADLTRIGGER} then {PADRTRIGGER} "..app.setting("xhbLRBar")..", {PADRTRIGGER} then {PADLTRIGGER} "..app.setting("xhbRLBar")..". X1/X2 are the extra bars."))
    for _, line in ipairs(bar.describe()) do say(line) end
    for _, line in ipairs(app.PartyNav.describe()) do say(line) end
    say(app.Log.blockedSummary())
    if app.loaded("EllesmereUIRaidFrames") then
        say("EllesmereUI Raid & Party Frames is also enabled. Turn it off to avoid duplicate party lists.")
    end
    if bar.lastError then say("Last display error: " .. tostring(bar.lastError)) end
    if bar.enabled then say(bar.faceStatus()) end
end

local function help()
    say(prompt("Press {PADFORWARD}, switch to the {PADRSHOULDER} page and release the stick on the AstraPad icon for options."))
    say(prompt("/apad opens options. Hold {PADLTRIGGER} + {PADBACK}, release both, then press {PAD4} for the same menu."))
    say("/apad hotbar lets you choose Auto, Xbox, PlayStation, Nintendo or Generic controller labels.")
    say("/apad triggers changes the double-tap layout and assignments. /apad layout moves the frames.")
    say(prompt("/apad frames changes party order, size, colors and {PAD1} confirmation. /apad guide on, off or wow changes the upper-left guide."))
    say("/apad forms sets temporary bars for stealth, forms and stances. /apad status shows the current page.")
    say("/apad minimap toggles the minimap button. Options > AddOns > AstraPad also has the settings.")
    say(prompt("D-pad up/down selects in a party and does nothing solo. {PAD2} clears. Left/right cycles enemies."))
    say(prompt("Hold {PADLSHOULDER} in a party. Up/down targets a member, right confirms your soft target, left returns to the previous target. {PAD1} targets you."))
    say(prompt("In the spellbook, {PAD3} assigns a spell and {PAD4} opens the slot editor. Use {PAD2} to go back."))
    say(prompt("Tap {PADRSHOULDER} for the next enemy. Hold it with {PAD4}/{PAD2}/{PAD1}/{PAD3} for sets 1–4, or up/right/down/left for 5–8."))
    say(prompt("Hold either trigger for actions, double-tap it or add the other trigger for another bar. /apad status shows each assignment."))
    say(prompt("With a trigger held, {PADLSHOULDER}/{PADRSHOULDER} cycle enemies, {PADRSTICK} uses the extra action and {PADBACK} edits slots."))
    say(prompt("Hold {PADLSHOULDER} + {PADRSHOULDER} for shortcuts. {PAD2} opens bags, {PAD3} opens the quest map, {PAD1} sets focus and {PAD4} shows buffs."))
    say("With both shoulders held, up selects the tracker, down opens chat, left/right change pages and tilting the right stick zooms.")
    say("/apad errors shows blocked actions for AstraPad.")
    say("/astrapad status, test party, edit, lock, top, tap 2–5, log, resetlayout")
    say("/astrapad bar 100 0 90 or /astrapad party 100 24 -300 (scale %, x, y).")
end

local function layout(prefix, scale, x, y)
    app.store(prefix .. "Scale", scale)
    if x then
        app.store(prefix .. "X", x)
        app.store(prefix .. "Y", y)
    end
    if prefix == "party" then party.layout() else view.refresh() end
end

local function command(message)
    if not app.active then
        say(app.blocked or "Waiting for login.")
        return
    end
    local cmd, arg = string.lower(message or ""):match("^%s*(%S*)%s*(.-)%s*$")
    if cmd == "status" then return status() end
    if cmd == "wheel" and app.SpellWheel then return app.SpellWheel.report() end
    if cmd == "errors" then return say(app.Log.blockedSummary()) end
    if cmd == "log" then
        if arg == "on" or arg == "off" then
            app.store("eventLog", arg == "on")
            say("Session log " .. arg .. ".")
        else
            app.Log.show(12)
            say("Use /astrapad log on or off. The log lasts until reload or logout.")
        end
        return
    end
    if cmd == "help" then return help() end
    if InCombatLockdown() then return say("Finish combat before changing the controls or layout.") end
    local options = app.Options
    local tab = ({hotbar=1, triggers=2, frames=3, layout=4, forms=5})[cmd]
    if tab then
        if options.open then return options.tab(tab) end
        return options.toggle(tab)
    end
    if cmd == "" or cmd == "options" then return options.toggle() end
    if options.open then options.close() end
    if cmd == "guide" then
        if arg == "" then arg = app.setting("guideMode") == "astrapad" and "off" or "on" end
        local mode = ({on="astrapad",off="off",wow="native"})[arg]
        if not mode then return say("Use /apad guide on, off or wow.") end
        app.store("guideMode",mode)
        app.Guide.refresh()
        say("Gamepad guide  "..app.Guide.status())
    elseif cmd == "minimap" then
        app.store("minimapButton", not app.setting("minimapButton"))
        app.Minimap.refresh()
        say("Minimap button "..(app.setting("minimapButton") and "enabled." or "hidden. Type /apad minimap to restore it."))
    elseif cmd == "test" and (arg == "" or arg == "party") then
        return party.toggleTest()
    elseif cmd == "edit" then
        return app.CrossbarEdit.toggle()
    elseif cmd == "top" or cmd == "lock" then
        local key = cmd == "top" and "xhbShowTop" or "xhbLock"
        if app.CrossbarEdit.active then app.CrossbarEdit.stop() end
        app.store(key, not app.setting(key))
        bar.notify()
        if cmd == "lock" then app.Binds.commit() end
        say((cmd == "top" and "Always show double-tap row" or "Lock hotbar") .. (app.setting(key) and " on." or " off."))
    elseif cmd == "tap" and arg:match("^[2-5]$") then
        app.store("xhbTapTicks", tonumber(arg))
        bar.refresh()
        say("Double-tap window set to " .. arg .. " checks.")
    elseif cmd == "bar" or cmd == "party" then
        local size, x, y = arg:match("^(%d+)%s+([+-]?%d+)%s+([+-]?%d+)$")
        size = tonumber(size or arg:match("^%d+$") or "")
        x, y = tonumber(x), tonumber(y)
        if not size or size < 60 or size > 180 or (x and (math.abs(x) > 1600 or math.abs(y) > 1000)) then
            return say("Use /astrapad " .. cmd .. " 100 or add x and y offsets. Scale is 60–180%.")
        end
        layout(cmd == "bar" and "xhb" or "party", size, x, y)
        say(cmd .. " at " .. size .. "%. Use /astrapad resetlayout to restore both positions and sizes.")
    elseif cmd == "resetlayout" then
        options.resetLayout("xhb")
        options.resetLayout("party")
        say("Default positions and sizes restored. Action slots are unchanged.")
    else
        help()
    end
end

SLASH_ASTRAPAD1 = "/astrapad"
SLASH_ASTRAPAD2 = "/apad"
SlashCmdList.ASTRAPAD = command
app.on("PLAYER_LOGIN", function()
    if not bar.enabled and not InCombatLockdown() then
        say("Cross hotbar did not start. Check /apad status.")
        return
    end
    say("v"..app.VERSION.." loaded. /apad for options, /apad help for controls.")
    if app.loaded("!XIVForever_Menus") then
        say("XIV Forever Menus is active and may hide addon menu entries. Turn it off for your usual menus.")
    end
    if not bar.slotMap().native then
        say("No native gamepad slots detected. Check /astrapad status before editing shared keyboard slots.")
    end
end)
