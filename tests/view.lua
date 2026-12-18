-- Run lua tests/view.lua from the project root using Lua 5.1.
-- Exercise the renderer against real slot maps and modes. Mocks keep drawing
-- state, not pixels. Check actual type size, alignment and input inside WoW.
local function noop() end
local now, created = 0, 0
function GetTime() return now end
function GetPhysicalScreenSize() return 1920, 1080 end
function InCombatLockdown() return false end
function CreateColor(...) return {...} end
function HasAction(a) return a % 4 ~= 0 end
function GetActionTexture(a) return a end
function GetActionInfo(a) return "spell", a end
function GetActionDisplayCount(a) return a % 3 == 0 and "3" or "" end
function IsCurrentAction(a) return a % 4 == 2 end
STANDARD_TEXT_FONT = "STANDARD"
UNIT_NAME_FONT = "LOCALIZED"
C_Timer = {After = function(_, fn) fn() end}
C_GamepadUI = {GetFirstGamepadActionStorageSlotIndex = function() return 181 end}
C_SpellActivationOverlay = {IsSpellOverlayed = function(id) return id % 4 == 3 end}
C_Spell = {GetSpellName = function(id) return "Ability " .. id end, GetSpellTexture = GetActionTexture}

local Frame = {}
Frame.__index = Frame
for name in ([[
    SetGradient SetSpacing SetJustifyH SetSnapToPixelGrid SetTexelSnappingBias
    SetVertexColor SetBlendMode SetDrawBling RegisterForDrag RegisterForClicks SetDrawEdge
    SetEdgeTexture SetSwipeColor SetReverse SetUseCircularEdge SetCountdownFont SetCooldown
    Clear SetFrameStrata SetShadowColor SetShadowOffset SetTexCoord RegisterEvent
]]):gmatch("%S+") do Frame[name] = noop end
local function new(parent)
    created = created + 1
    return setmetatable({alpha = 1, shown = true, parent = parent, points = {}, scale = 1, scripts = {}}, Frame)
end
Frame.CreateTexture, Frame.CreateMaskTexture, Frame.CreateFontString = new, new, new
Frame.GetCountdownFontString = new
function Frame:SetHideCountdownNumbers(x) self.numbers = not x end
function Frame:SetColorTexture(r,g,b,a) assert(r and g and b) self.color = {r,g,b,a} end
Frame.SetTextColor = Frame.SetColorTexture
function Frame:SetTexture(t) self.tex = t end
function Frame:SetVertexColor(...) self.vertex = {...} end
function Frame:SetSnapToPixelGrid(snap) self.snap = snap end
function Frame:SetTexelSnappingBias(bias) self.bias = bias end
function Frame:SetTexCoord(...) self.uv = {...} end
function Frame:SetAtlas(atlas) self.atlas = atlas end
function Frame:SetSwipeTexture(v) self.swipe = v end
function Frame:SetParent(x) self.parent = x end
function Frame:GetParent() return self.parent end
function Frame:SetAlpha(a) self.alpha = a end
function Frame:GetAlpha() return self.alpha end
function Frame:SetScale(s) assert(s > 0) self.scale = s end
function Frame:SetPoint(...) table.insert(self.points, {...}) end
function Frame:ClearAllPoints() self.points = {} end
function Frame:SetAllPoints(v) self.points = {{"ALL", v or self.parent}} end
function Frame:SetText(t) self.text = t end
function Frame:GetStringWidth() return #tostring(self.text or "") * 6 end
function Frame:SetFont(font, size) assert(font and size > 0) self.font = font end
function Frame:SetSize(w, h) assert(w > 0 and h > 0) self.width, self.height = w, h end
function Frame:SetWidth(w) self.width = w end
function Frame:SetWordWrap(v) self.wrap = v end
function Frame:GetWidth() return self.width end
function Frame:GetHeight() return self.height end
function Frame:SetFrameLevel(lv) self.level = lv end
function Frame:GetFrameLevel() return self.level or 1 end
function Frame:GetEffectiveScale() return self.scale * (self.parent and self.parent:GetEffectiveScale() or 1) end
function Frame:SetShown(s) self.shown = s end
function Frame:IsShown() return self.shown end
function Frame:Show() self.shown = true end
function Frame:Hide() self.shown = false end
function Frame:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function Frame:AddMaskTexture(mask) assert(not self.mask, "Duplicate mask") self.mask = mask end
function Frame:RemoveMaskTexture(mask) assert(self.mask == mask, "Missing mask") self.mask = nil end
function Frame:SetScript(name, handler) self.scripts[name] = handler end
Frame.HookScript = Frame.SetScript
function CreateFrame(_, name, parent)
    local f = new(parent)
    if name then assert(not _G[name], "Duplicate frame " .. name) _G[name] = f end
    return f
end
function CreateFont() return new() end
UIParent = new()
UIParent:SetSize(1920, 1080)

local app = {Binds = {onCommit = noop}, Log = {add = noop}}
for _, file in ipairs({"Core", "Media", "Actions", "Controls", "Pad", "Layout", "Theme", "Crossbar", "CrossbarView", "CrossbarEdit"}) do
    assert(loadfile("AstraPad/" .. file .. ".lua"))("AstraPad", app)
end
local bar, view, edit = app.Crossbar, app.CrossbarView, app.CrossbarEdit
local theme = app.Theme
local attributes = {["xiv-mode"] = "none", ["xiv-set"] = 1}
bar.header = {GetAttribute = function(_, k) return attributes[k] end}
bar.enabled = true

local function advance()
    now = now + 1
    view.update()
end

local function checkSlot(slot, flat)
    local group = slot.group
    assert(slot.icon.mask == (not flat and slot.mask or nil))
    assert(#slot.icon.points > 0, "Icon lost its anchor when switching themes")
    assert(slot.scripts.OnEnter and slot.scripts.OnDragStart)
    local line = app.setting("xhbDoubleLayout") ~= "cross"
    assert(group.strip == (line and group.row == "top"))
    if group.row == "top" then
        local corner = (slot.index - 1) % 4 + 1
        local offset = line and 0 or view.geo.spots[corner][2]
        assert(math.abs(slot.points[1][5] * slot.scale + offset) < 0.001, "Incorrect upper slot position")
        assert(group.clusters[1].shown == app.setting("xhbWX8"))
        assert(group.clusters[2].shown)
        local piece = slot:GetParent().guide[corner]
        assert(piece.points[1][2] == (line and slot or slot:GetParent()), "Guide anchored to wrong slot")
    end
    -- Layout applies to every slot. Hidden actions are populated on reveal.
    if not slot:IsVisible() then
        assert(not slot.ants:IsShown(), "A hidden slot is still animating")
        return
    end
    assert(slot.frame.shown == (not flat and slot.filled))
    assert(slot.cooldown.numbers == app.setting("xhbCooldownText"))
    if group.row == "top" then
        local tag = group.side == "L" and "wxl" or "wxr"
        assert(slot.action == bar.routeSlot(tag, slot.index))
    end
    if flat then
        assert(slot.skin.rim.shown)
        assert(slot.skin.badge.shown == (app.setting("xhbGuide") and (not group.strip or group.lit)))
        assert(slot.cooldown.swipe == "Interface\\Buttons\\WHITE8X8")
        assert(slot.count.font == STANDARD_TEXT_FONT)
        local expected = slot.action % 4 == 3 and "proc" or IsCurrentAction(slot.action) and "current"
            or group.lit and "held" or "idle"
        assert(slot.edgeState == expected, "Wrong border on " .. group.key)
    else
        assert(not slot.skin or not slot.skin.rim.shown)
        assert(slot.count.font == UNIT_NAME_FONT)
        assert(slot.cooldown.swipe == view.RECAST.dark)
    end
end

local function checkUpperRow()
    local g = view.geo
    local previous
    for _, key in ipairs({"topL", "topR"}) do
        local group = view.groups[key]
        for _, cluster in ipairs(group.clusters) do
            if cluster.shown then
                local center = g[key][1] + (cluster.points[1][4] * cluster.scale - group.width / 2) * group.scale
                local half = cluster.width * cluster.scale * group.scale / 2
                if not group.strip and not group.spot[1] then
                    local shift = (g.sideW - g.diamondW) * group.scale / 2
                    local desired = g[key][1] + (key == "topL" and -shift or shift)
                    assert(math.abs(center - desired) < 0.001, "Face only must keep the outer diamond in place")
                end
                assert(not previous or previous <= center - half, "Upper clusters overlap")
                previous = center + half
                assert(g.topY + cluster.height * cluster.scale * group.scale / 2 <= g.mainTop, "Upper row reaches main bar")
                if group.strip then
                    local endX = 0
                    for _, slot in ipairs(cluster.slots) do
                        local x = slot.points[1][4] * slot.scale
                        assert(x >= endX, "Line buttons overlap")
                        endX = x + slot.width * slot.scale
                    end
                end
            end
        end
    end
end

local function check(flat)
    view.restyle()
    bar.notify()
    assert(not bar.lastError, bar.lastError)
    assert(view.geo.modern == flat)
    local line = app.setting("xhbDoubleLayout") ~= "cross"
    local scale = line and 1 or app.setting("xhbXrossScale") / 100
    assert(view.geo.topHeight == (line and math.floor(view.geo.size * 0.66 + 0.5) or view.geo.diamondH * scale))
    assert(view.groups.topL.scale == scale and view.groups.topR.scale == scale)
    assert(view.groups.mainL.scale == 1 and view.groups.mainR.scale == 1)
    local labels = {WXL = flat and "2L", WXR = flat and "2R", RL = "2"}
    for _, mode in ipairs({"none", "L", "R", "WXL", "WXR", "LR", "RL", "PICK", "none"}) do
        attributes["xiv-mode"] = mode
        bar.notify()
        assert(not bar.lastError, bar.lastError)
        advance()
        assert(view.setNumber.text == (labels[mode] or "1"), "Route label for " .. mode)
        assert(view.groups.topL.shown == (app.setting("xhbShowTop") or mode == "WXL"))
        assert(view.groups.topR.shown == (app.setting("xhbShowTop") or mode == "WXR"))
        for _, slot in ipairs(view.slots) do checkSlot(slot, flat) end
        if not app.setting("xhbWXSeparate") then checkUpperRow() end
        view.flash(1)
        advance()
    end
    edit.active, edit.source = true, bar.slotFor(1, "L", 1)
    for mode, key in pairs({L = "mainL", WXL = "topL", WXR = "topR"}) do
        attributes["xiv-mode"] = mode
        bar.notify()
        local group = view.groups[key]
        for i, line in ipairs(group.help) do
            local slot = group.slots[i]
            local visible = slot.filled and slot:GetParent().shown and app.setting("xhbHelp")
            assert(line.text.shown == visible, "Wrong spell name visibility")
            if visible then
                local height = (edit.WINDOW_H + edit.WINDOW_RISE) * view.geo.size
                if key == "mainL" then height = height + view.geo.mainTop end
                assert(line.text.points[1][5] * group.helpFrame.scale * group.scale > height, "Spell name overlaps editor")
            end
        end
    end
    assert(edit.window.iconEdge.shown == flat and edit.window.gloss.shown ~= flat)
    attributes["xiv-mode"] = "PICK"
    bar.notify()
    assert(view.pick.shown and edit.window.shown)
    assert(view.pick.points[1][5] == -view.geo.mainY, "Picker overlaps the editor")
    edit.active, edit.source = false, nil
    attributes["xiv-mode"] = "none"
    bar.notify()
    assert(not bar.lastError, bar.lastError)
    view.sample(UIParent, "recast")
    view.sample(UIParent, "fade")
end

app.Theme = nil
check(false)
app.Theme = theme
-- 3840 x 2160 reference captures. The player frame ends at
-- y=1550. Measure from the bottom anchor, including active-side growth.
do
    app.store("style", "modern")
    app.store("xhbDoubleLayout", "cross")
    view.refresh()
    local g = view.geo
    assert(g.size == 40 and g.mainW == 547 and g.diamondH == 87.5)
    assert(g.topScale == 0.85 and g.topL[1] == g.mainL[1]-105 and g.topR[1] == g.mainR[1]+105)
    for _, eight in ipairs({true,false}) do
        app.store("xhbWX8",eight)
        view.refresh()
        for _, key in ipairs({"topL","topR"}) do
            local group = view.groups[key]
            local cluster = group.clusters[(eight and key=="topL") and 1 or 2]
            assert(cluster.shown)
            local center = g[key][1] + (cluster.points[1][4]*cluster.scale - group.width/2)*group.scale
            local offset = (center-g.middle)*2
            assert(math.abs(offset - (key=="topL" and -611 or 611)) < 2, "XIV 4K reference offset")
        end
    end
    app.store("xhbWX8",true)
    print("PASS: outer diamond centers match the 4K XIV reference within two pixels in four and eight button layouts")
    local top = 2160 - 2 * (app.setting("xhbY") + g.height)
    local main = top + 2 * g.mainTop
    assert(top - g.topHeight * (g.grown - 1) > 1550, "Upper diamond reaches player frame")
    assert(main - (top + 2 * g.topHeight) >= g.diamondH * (g.grown - 1), "Main bar expands into upper bar")
    assert(view.stem.shown and not view.divider.shown)
    assert(-view.setNumber.points[1][5] > g.mainTop + g.diamondH, "Set number belongs below the diamonds")
    for _, size in ipairs({60, 85, 100}) do
        for _, distance in ipairs({0, 40, 105, 180}) do
            app.store("xhbXrossScale", size)
            app.store("xhbXrossSpread", distance)
            view.refresh()
            local f = view.geo
            assert(f.topScale == size / 100 and f.topL[1] == f.mainL[1] - distance)
            assert(f.topR[1] == f.mainR[1] + distance and f.topWidth == view.tops.L.width)
            assert(math.abs((f.height - f.mainTop) - (g.height - g.mainTop)) < 0.001)
            assert(view.groups.topL.scale == f.topScale and view.groups.mainR.scale == 1)
            checkUpperRow()
        end
    end
    app.store("xhbDoubleLayout", "line")
    view.refresh()
    local line = view.geo
    app.store("xhbXrossScale", nil)
    app.store("xhbXrossSpread", nil)
    view.refresh()
    assert(view.geo.key == line.key and line.topHeight == 26 and view.groups.topL.scale == 1)
    assert(line.mainW == g.mainW and line.height - line.mainTop == g.height - g.mainTop)
    print("PASS: compact main bar, 4K player clearance, independent upper size and spacing and stable bottom anchor")
end
for i, size in ipairs({40, 28, 64}) do
    app.store("xhbButton", size)
    app.store("xhbButtonGap", ({2, 0, 16})[i])
    app.store("xhbGuide", i ~= 3)
    app.store("xhbWXSeparate", i == 2)
    app.store("xhbCooldownText", i ~= 2)
    app.store("xhbShowTop", i ~= 3)
    app.store("xhbDisplayType", i == 3 and 2 or 1)
    for _, eight in ipairs({true, false}) do
        app.store("xhbWX8", eight)
        for _, layout in ipairs({"line", "cross"}) do
            app.store("xhbDoubleLayout", layout)
            view.refresh()
            assert(view.groups.topL.strip == (layout == "line"), "Layout did not update on refresh")
            app.store("style", "modern")
            check(true)
            app.store("style", "xiv")
            check(false)
        end
    end
end
print("PASS: line and cross in both themes, four/eight slots, guides, routes, cooldowns and editor")

local before = created
for _ = 1, 3 do
    app.store("xhbDoubleLayout", "line")
    app.store("style", "modern")
    check(true)
    app.store("xhbDoubleLayout", "cross")
    app.store("style", "xiv")
    check(false)
end
assert(before == created, "Theme switches created extra frames or textures")
print("PASS: same-scale theme round trips preserve masks and anchors and reuse regions")

-- Follow the active EUI skin using the actual Theme.refresh dispatcher.
-- Change looks during a pending swap and during its confirmation prompt.
local look = "ellesmere"
EllesmereUI = {RenderedLook = function() return look end}
C_Texture = {GetAtlasInfo = function() return {width = 45, height = 45} end}
app.active = true
app.Options = {open = false}
app.store("style", "modern")
app.store("xhbButton", 40)
app.store("xhbGuide", true)
local w, d, p = edit.window, edit.dialogFrame, edit.prompt
local selected = bar.slotFor(1, "L", 1)
edit.active, edit.source = true, selected
attributes["xiv-mode"] = "L"

local function color(region, r, g, b)
    assert(region.color[1] == r and region.color[2] == g and region.color[3] == b, "Wrong " .. look .. " color")
end
local function checkPanel(frame, highlighted)
    assert(frame:IsVisible(), "Missing panel in " .. look)
    if highlighted then
        color(frame.astraPanel[1], theme.accent())
    else
        color(frame.astraPanel[1], theme.edge())
        color(frame.astraPanel[3], theme.background())
    end
end
local function checkSkin(key)
    look = key
    theme.refresh()
    assert(view.geo.skinKey == key)
    for _, slot in ipairs(view.slots) do
        local skin = slot.skin
        local native = key ~= "ellesmere"
        assert(skin.rim.shown == not native and skin.edge.shown == not native,
            "Extra square border under " .. key)
        if native then
            assert(slot.icon.points[1][1] == "ALL" and slot.icon.points[1][2] == slot, "Inset behind stock art")
            assert(skin.ring.snap == false and skin.ring.bias == 0)
            assert(skin.fill.color[1] == 0 and skin.fill.color[4] == 0.5)
            if slot:IsVisible() then
                assert(skin.ringGlow.shown == (slot.edgeState ~= "idle"), "Wrong stock highlight")
                assert(skin.ringGlow.points[1][2] == skin.ring, "Stock highlight shifted off its frame")
            end
        else
            assert(not (skin.ringGlow and skin.ringGlow.shown))
            assert(slot.icon.points[1][4] > 0, "Flat button lost its inset")
        end
        assert(skin.fill.mask == slot.icon.mask and skin.hover.mask == slot.icon.mask, "Corner mask mismatch")
        if key == "classic" then
            assert(skin.ring.shown and not slot.icon.mask)
            assert(skin.ring.tex == (slot.filled and "Interface\\Buttons\\UI-Quickslot2" or "Interface\\Buttons\\UI-Quickslot"))
        elseif key == "blizzard" or key == "forever" then
            assert(skin.ring.shown and skin.ring.atlas == "UI-HUD-ActionBar-IconFrame")
            assert(skin.ring.points[1][1] == "TOPLEFT" and skin.ring.points[1][2] == slot)
            assert(skin.ring.width == view.SIZE * 46 / 45 and skin.ring.height == view.SIZE)
            assert(skin.roundMask.points[1][1] == "CENTER")
            assert(skin.roundMask and slot.icon.mask == skin.roundMask, "Stock mask lost on theme switch")
        else
            assert(not slot.icon.mask and not (skin.ring and skin.ring.shown))
        end
    end
    assert(edit.active and edit.source == selected)
    checkPanel(p.surface)
    assert(not p.box.shown and p.glyph.cap.shown and not p.glyph.icon.shown)
    assert(p.text.font == STANDARD_TEXT_FONT and p.glyph.text.font == STANDARD_TEXT_FONT)
    for _, part in pairs(w.band) do assert(not part.shown, "Starlight band visible on " .. key) end
    assert(not w.gloss.shown and w.icon.mask ~= w.iconMask)
    assert(w.iconEdge.shown == (not edit.dialog and key == "ellesmere"), "Extra editor border")
    if edit.dialog then
        assert(not w.surface.shown and not w.title.shown and not w.foot.shown)
        assert(not (w.skin.ring and w.skin.ring.shown), "Preview ring visible behind dialog")
        checkPanel(d.surface)
        assert(not d.frame.shown and d.text.font == STANDARD_TEXT_FONT)
        for i, button in ipairs(d.buttons) do
            assert(not button.art.shown and button.text.font == STANDARD_TEXT_FONT)
            checkPanel(button.surface, i == edit.dialog.choice)
        end
    else
        checkPanel(w.surface)
        color(w.title, theme.accent())
        assert(w.name.font == STANDARD_TEXT_FONT and w.title.font == STANDARD_TEXT_FONT)
        assert(w.title.text:find(app.ICON, 1, true) and w.title.text:find("Edit Hotbar", 1, true))
        if key == "classic" then
            assert(w.skin.ring.shown and w.skin.ring.tex:match("UI%-Quickslot2$"))
        elseif key == "blizzard" or key == "forever" then
            assert(w.skin.ring.shown and w.icon.mask == w.skin.roundMask)
        else
            assert(not w.icon.mask and not (w.skin.ring and w.skin.ring.shown))
        end
        assert(w.items[1].glyph.cap.shown and not w.items[1].glyph.icon.shown)
    end
end

local keys = {"ellesmere", "forever", "blizzard", "classic", "ellesmere"}
for _, key in ipairs(keys) do checkSkin(key) end
print("PASS: native icons, empty backgrounds, highlights and editor previews share a single frame")
do
    -- The retail sheet is applied with custom UVs and no return value.
    EllesmereUI.StockAtlas = function(region)
        region:SetTexture("retail")
        region:SetTexCoord(0.1, 0.3, 0.2, 0.4)
    end
    local oldScale = UIParent.scale
    UIParent:SetScale(0.64)
    look = "blizzard"
    theme.refresh()
    local states = {}
    for _, slot in ipairs(view.slots) do
        local skin = slot.skin
        assert(skin.ring.tex == "retail" and skin.ringGlow.tex == "retail")
        assert(skin.ring.uv[1] == 0.1 and skin.ringGlow.uv[1] == 0.1)
        assert(skin.badge.points[1][4] < 0 and skin.badge.points[1][5] > 0)
        if slot:IsVisible() then
            states[slot.edgeState] = true
            local glow = skin.ringGlow
            if slot.edgeState == "idle" then
                assert(not glow.shown)
            else
                local rgb = ({held = {theme.accent()}, current = {1,1,1}, proc = {1,0.75,0.12}})[slot.edgeState]
                assert(glow.shown and glow.vertex[1] == rgb[1] and glow.vertex[2] == rgb[2] and glow.vertex[3] == rgb[3])
            end
        end
    end
    assert(states.held and states.current and states.proc and states.idle)
    assert(w.skin.ring.tex == "retail" and not w.iconEdge.shown)
    checkSkin("forever")
    for _, slot in ipairs(view.slots) do
        assert(slot.skin.ring.uv[1] == 0 and slot.skin.ringGlow.uv[1] == 0, "Retail crop leaked into Forever")
    end
    assert(w.skin.ring.uv[1] == 0)
    EllesmereUI.StockAtlas = nil
    UIParent:SetScale(oldScale)
    checkSkin("ellesmere")
end
print("PASS: Blizzard sheet coordinates reset on Forever and active highlights track the ring at fractional scale")
do
    local getInfo = C_Texture.GetAtlasInfo
    for _, missing in ipairs({"UI-HUD-ActionBar-IconFrame", "UI-HUD-ActionBar-IconFrame-Mask"}) do
        C_Texture.GetAtlasInfo = function(name)
            if name ~= missing then return getInfo(name) end
        end
        look = "forever"
        theme.refresh()
        for _, slot in ipairs(view.slots) do
            local skin = slot.skin
            assert(not skin.ring.shown and not skin.ringGlow.shown and not slot.icon.mask)
            assert(skin.rim.shown and skin.edge.shown and not skin.fill.mask, "Missing square fallback")
        end
        assert(w.iconEdge.shown and not w.skin.ring.shown and not w.icon.mask)
        checkSkin("ellesmere")
    end
    C_Texture.GetAtlasInfo = getInfo
end
print("PASS: unavailable stock frames or masks leave one clean fallback border")
edit.dialog = {replace = false, choice = 2, action = selected}
for _, key in ipairs(keys) do
    checkSkin(key)
    assert(edit.dialog.choice == 2, "Skin change moved confirmation to Yes")
    edit.choose(-1)
    checkPanel(d.buttons[1].surface, true)
    checkPanel(d.buttons[2].surface, false)
    edit.choose(1)
end
app.store("style", "xiv")
theme.refresh()
assert(edit.active and edit.source == selected and edit.dialog.choice == 2)
assert(w.band.left.shown and w.gloss.shown and w.icon.mask == w.iconMask and w.title.font == view.FONT_HELP)
assert(w.title.text == "Edit Hotbar", "Starlight mode should keep its original title")
assert(d.frame.shown and d.buttons[2].art.shown and p.box.shown and p.glyph.icon.shown)
assert(not w.surface.shown and not d.surface.shown and not p.surface.shown and not p.glyph.cap.shown)
app.store("style", "modern")
edit.dialog, edit.source = nil, nil
attributes["xiv-mode"] = "none"
theme.refresh()
assert(w.items[1].text.text == "Options" and w.items[1].glyph.text.text == "Y")
assert(w.items[1].glyph.cap.shown and w.items[2].glyph.cap.shown)
print("PASS: live EUI skins, button rings, editor panels, hints, confirmation selection and Starlight restoration")

do
    for _, family in ipairs({
        {"shapes", "Triangle", "Touchpad"}, {"nintendo", "X", "-"},
        {"generic", "North", "Back"}, {"letters", "Y", "Back"},
    }) do
        app.store("buttonHints",family[1])
        app.Pad.refreshHints(true)
        assert(w.items[1].glyph.text.text==family[2] and w.items[2].glyph.text.text==family[3])
        edit.dialog = {replace = false, choice = 2, action = selected}
        edit.refresh()
        assert(d.hint.text:find(app.Pad.keyName("PAD1").." Confirm",1,true))
        assert(d.hint.text:find(app.Pad.keyName("PAD2").." Cancel",1,true))
        edit.dialog = nil
        edit.refresh()
    end
    app.store("buttonHints","auto")
    print("PASS: switching labels refreshes open editor prompts and confirmation buttons")
end

edit.outside = {texture = 42, name = ("A very long localized spell name "):rep(6)}
edit.refresh()
assert(w.name.wrap == false and w.name.width < w.width - w.icon.width)
assert(w.icon.points[1][4] > 0 and w.name.points[1][4] + w.name.width < w.width)
edit.outside.name = "Flash Heal"
edit.refresh()
assert(w.name.width == 0 and w.name.text == "Flash Heal", "Short name inherited truncation")
assert(w.icon.points[1][4] > w.width / 4, "Short spell name is off-center")
print("PASS: long spell names stay inside the panel and normal names recenter")

-- One shoulder picks a set. Both shoulders replace that panel with the
-- shortcut strip, including when the modifier is released first.
edit.active, edit.outside = false, nil
local strip = view.shortcuts
local function chord(mode, both)
    attributes["xiv-mode"] = mode
    attributes["xiv-layer-on"] = both and 1 or nil
    bar.notify()
    assert(not bar.lastError, bar.lastError)
    assert(view.pick.shown == (mode == "PICK" and not both), "Set picker visibility")
    assert(strip.shown == (mode == "PICK" and both), "Shortcut visibility")
end
for _, layout in ipairs({"line", "cross"}) do
    app.store("xhbDoubleLayout", layout)
    for _, key in ipairs({"ellesmere", "classic", "forever", "blizzard", "xiv"}) do
        look = key
        app.store("style", key == "xiv" and "xiv" or "modern")
        theme.refresh()
        for _, profile in ipairs({
            {"letters",288,32,0,64,96}, {"shapes",256,32,0,64,96},
            {"nintendo",288,0,32,96,64}, {"generic",288,128,160,192,224},
        }) do
            local hints = profile[1]
            app.store("buttonHints", hints)
            chord("PICK", false)
            for i=1,4 do
                local uv = view.pick.pieces[4+i].uv
                assert(uv[1]*512==profile[2+i] and uv[3]*512==profile[2], "incorrect glyph for "..hints..i)
                assert((uv[2]-uv[1])*512==32 and (uv[4]-uv[3])*512==32)
            end
            chord("PICK", true)
            assert(view.pick.bg == nil and view.pick.width < 200 and view.pick.height < 95)
            for i, face in ipairs({7, 6}) do
                local icon = strip.keys[i]
                assert(icon.width == 18 and icon.height == 18)
                for n, value in ipairs(view.pick.pieces[face].uv) do
                    assert(icon.uv[n] == value, "Incorrect shortcut icon for "..hints)
                end
            end
            assert(#strip.keys == 2 and strip.height == 28 and strip.width < 230)
            for i, action in ipairs({"Bags", "Quest map"}) do
                assert(strip.actions[i].text == action)
                assert(strip.actions[i]:GetStringWidth() < strip.width / 2)
            end
            assert(strip.points[1][1] == "BOTTOM" and strip.pill.left.shown == (key == "xiv"))
            if key ~= "xiv" then
                checkPanel(strip)
            else
                assert(not strip.astraPanel[1].shown)
            end
            local shown = app.setting("xhbShowTop")
            app.store("xhbShowTop", false)
            chord("PICK", true)
            assert(strip.points[1][5] == 6 - view.geo.mainTop, "Anchor to the main bar")
            chord("PICK", false)
            local anchor = view.pick.points[1]
            assert(anchor[1] == "BOTTOM" and anchor[2] == view.root and anchor[3] == "TOP")
            assert(anchor[4] == 0 and anchor[5] == strip.points[1][5], "Match shortcut spacing")
            app.store("xhbShowTop", shown)
            local total = created
            chord("PICK", false)
            chord("PICK", true)
            assert(created == total, "Repeated shoulder chord allocated new regions")
            chord("none", true)
            chord("none", false)
        end
    end
end
print("PASS: set-picker glyph positions and shortcuts for Xbox, PlayStation, Nintendo and Generic in every skin and layout")

-- A held upper bar used to print item and spell names across the player
-- frame. Exercise opt-in, then turn names off again on the same live bar.
do
    local oldInfo, oldItem = GetActionInfo, C_Item
    function GetActionInfo(a) return a % 2 == 0 and "item" or "spell", a end
    C_Item = {GetItemNameByID = function(id) return "Healing potion " .. id end}
    app.store("xhbShowTop",true)
    app.store("xhbWX8",true)
    app.store("xhbCooldownText",true)
    assert(app.setting("xhbHelp") == false)
    for _, skin in ipairs({"modern","xiv"}) do
        app.store("style",skin)
        for _, layout in ipairs({"cross","line"}) do
            app.store("xhbDoubleLayout",layout)
            for mode,key in pairs({L="mainL",R="mainR",WXL="topL",WXR="topR",LR="both",RL="both"}) do
                attributes["xiv-mode"] = mode
                for _, names in ipairs({false,true,false}) do
                    app.store("xhbHelp",names)
                    bar.notify()
                    assert(not bar.lastError,bar.lastError)
                    local group = view.groups[key]
                    assert(group.helpFrame.shown == names)
                    for i,slot in ipairs(group.slots) do
                        local line = group.help[i]
                        assert(line.text.shown == (names and slot.filled))
                        if not names then
                            assert(not slot.name and line.text.text == "")
                            assert(not line.bg or not line.bg.shown)
                        end
                        if slot.filled then
                            assert(slot.icon.shown and slot.cooldown.numbers)
                            assert(slot.count.text == GetActionDisplayCount(slot.action))
                        end
                    end
                end
            end
        end
    end
    GetActionInfo,C_Item=oldInfo,oldItem
    print("PASS: no spell or item names by default, opt-in and clean removal without losing icons, counts or timers")
end

-- Count API reads with every action occupied. Hold timers until all events
-- from a simulated frame have arrived, as opposed to the immediate mock above.
do
    local priorAfter, priorAPI, priorInfo = C_Timer.After, C_ActionBar, GetActionInfo
    local priorOverlay, priorNav = C_SpellActivationOverlay.IsSpellOverlayed, app.PartyNav
    local priorMode, priorTop, priorEight = attributes["xiv-mode"], app.setting("xhbShowTop"), app.setting("xhbWX8")
    local priorDuration, priorSet, priorLegacy = Frame.SetCooldownFromDurationObject, Frame.SetCooldown, GetActionCooldown
    local callback, proc, reads, empty
    local function reset()
        reads = {has=0, icon=0, info=0, cooldown=0, tint=0, unit=0}
    end
    local function fire(event, unit)
        for _, fn in ipairs(app.handlers[event]) do fn(event, unit) end
    end
    C_Timer.After = function(delay, fn)
        assert(delay == 0 and not callback, "Duplicate timer in one frame")
        callback = fn
    end
    local function flush()
        local fn = assert(callback, "Refresh was never scheduled")
        callback = nil
        fn()
    end
    local function counts(visible, full)
        local actions = full and visible or 0
        assert(reads.has == actions and reads.icon == actions and reads.info == actions, "Unexpected action reads")
        assert(reads.cooldown == actions, "Both Starlight sweeps must share one read")
        assert(reads.tint == visible and reads.unit == 1, "Tints must share the selected unit")
    end
    app.PartyNav = {rangeUnit=function() reads.unit = reads.unit + 1 end}
    C_ActionBar = {
        HasAction=function(a) reads.has=reads.has+1 return a ~= empty end,
        GetActionTexture=function(a) reads.icon=reads.icon+1 return a end,
        IsUsableAction=function() reads.tint=reads.tint+1 return true, false end,
        GetActionCooldownDuration=function(a) reads.cooldown=reads.cooldown+1 return {id=a} end,
    }
    function Frame:SetCooldownFromDurationObject(value) self.duration=value end
    function GetActionInfo(a) reads.info=reads.info+1 return "spell",a end
    C_SpellActivationOverlay.IsSpellOverlayed=function(id) return id==proc end
    app.store("xhbShowTop",false)
    app.store("xhbWX8",false)
    app.store("style","xiv")
    attributes["xiv-mode"]="none"
    reset()
    view.refresh()
    advance()
    counts(16,true)
    reset()
    fire("UNIT_POWER_UPDATE","party1")
    assert(not callback)
    fire("UNIT_POWER_UPDATE","player")
    fire("ACTIONBAR_UPDATE_USABLE")
    fire("ACTION_USABLE_CHANGED")
    fire("SPELL_UPDATE_USABLE")
    flush()
    counts(16,false)
    for _, first in ipairs({true,false}) do
        reset()
        if first then fire("UNIT_POWER_UPDATE","player") end
        fire("SPELL_UPDATE_COOLDOWN")
        fire("ACTIONBAR_UPDATE_COOLDOWN")
        if not first then fire("UNIT_POWER_UPDATE","player") end
        flush()
        counts(16,true)
    end
    local slot = view.groups.mainL.slots[1]
    assert(slot.cooldown.duration == slot.recast.duration and slot.cooldown.duration.id == slot.action)
    assert(slot.rangeKind == "spell" and slot.rangeID == slot.action)
    print("PASS: power and usability coalesce, full events win in either order, visible sweeps share one read")

    -- One dormant proc on the hidden combo bar must not drive OnUpdate.
    proc = bar.routeSlot("lr",1)
    fire("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW")
    flush()
    advance()
    assert(not view.driver:IsVisible())
    reset()
    attributes["xiv-mode"]="LR"
    view.refresh()
    advance()
    counts(8,true)
    local extra = view.groups.both.slots[1]
    assert(extra.action == proc and extra.ants:IsVisible() and view.driver:IsVisible())
    local frame = view.antsFrame
    advance()
    assert(view.antsFrame ~= frame)
    reset()
    fire("SPELL_UPDATE_CHARGES")
    attributes["xiv-mode"]="WXL"
    view.refresh()
    flush() -- The trigger transition already fulfilled the queued event.
    advance()
    counts(20,true)
    assert(not extra.ants:IsShown() and not view.driver:IsVisible())
    local top = view.groups.topL.slots[5]
    assert(top:IsVisible() and top.action == bar.routeSlot("wxl",5))
    proc = top.action
    UIParent:Hide()
    fire("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW")
    flush()
    assert(not top.ants:IsShown())
    UIParent:Show()
    reset()
    view.root.scripts.OnShow(view.root)
    flush()
    counts(20,true)
    assert(top.ants:IsVisible())
    proc = nil
    fire("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE")
    flush()
    advance()
    assert(not top.ants:IsShown() and not view.driver:IsVisible())
    print("PASS: hidden proc sleeps, held combo and face-only slots refresh on reveal, visible procs animate and stop")

    -- Older cooldown clients supply a table or scalar results. Replacing
    -- an action must clear the previous spell's range metadata as well.
    C_ActionBar.GetActionCooldownDuration=nil
    C_ActionBar.GetActionCooldown=function(a)
        reads.cooldown=reads.cooldown+1
        return {startTime=a,duration=15,modRate=2}
    end
    function Frame:SetCooldown(start, duration, rate) self.start,self.seconds,self.rate=start,duration,rate end
    function GetActionInfo(a) reads.info=reads.info+1 return "item",a+1000 end
    reset()
    view.refreshSlots()
    counts(20,true)
    assert(top.rangeKind=="item" and top.rangeID==top.action+1000)
    assert(top.cooldown.start==top.action and top.recast.start==top.action and top.recast.rate==2)
    C_ActionBar.GetActionCooldown=nil
    function GetActionCooldown(a) reads.cooldown=reads.cooldown+1 return a,30 end
    function GetActionInfo(a) reads.info=reads.info+1 return "macro",a,"spell" end
    reset()
    view.refreshSlots()
    counts(20,true)
    assert(top.cooldown.seconds==30 and top.recast.seconds==30)
    assert(not top.rangeKind and not top.rangeID)
    GetActionInfo=priorInfo
    view.refreshSlots()
    assert(top.rangeKind=="spell")
    empty=top.action
    view.refreshSlots()
    assert(not top.filled and not top.rangeKind and not top.rangeID)
    C_Timer.After,C_ActionBar=priorAfter,priorAPI
    C_SpellActivationOverlay.IsSpellOverlayed,app.PartyNav=priorOverlay,priorNav
    Frame.SetCooldownFromDurationObject,Frame.SetCooldown,GetActionCooldown=priorDuration,priorSet,priorLegacy
    attributes["xiv-mode"]=priorMode
    app.store("xhbShowTop",priorTop)
    app.store("xhbWX8",priorEight)
    view.refresh()
    print("PASS: both legacy cooldown formats and range metadata after spell, item, macro and empty transitions")
end
