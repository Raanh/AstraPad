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
function Frame:SetClampedToScreen(v) self.clamped = v end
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
        assert(view.groups[key].shown and edit.window.shown)
        assert(edit.window.name.shown and edit.window.name.text == "Ability " .. edit.source)
        local anchor = edit.window.points[1]
        assert(anchor[1] == "BOTTOM" and anchor[2] == view.root and anchor[3] == "TOPLEFT")
        assert(anchor[4] == view.geo.middle and anchor[5] == edit.WINDOW_RISE * view.geo.size)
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
assert(w.clamped, "Editor confirmation can leave the screen")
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

-- An older profile can still contain the retired name-strip setting.
-- Held bars should never request spell or item names, even on a slot change.
do
    local oldInfo, oldItem, oldName = GetActionInfo, C_Item, C_Spell.GetSpellName
    local oldMode, legacy = attributes["xiv-mode"], app.db().xhbHelp
    local names = 0
    local function readName(id) names = names + 1 return "Action " .. id end
    function GetActionInfo(a) return a % 2 == 0 and "item" or "spell", a end
    C_Item = {GetItemNameByID = readName}
    C_Spell.GetSpellName = readName
    app.db().xhbHelp = true
    app.store("xhbShowTop",true)
    app.store("xhbWX8",true)
    app.store("xhbCooldownText",true)
    for _, skin in ipairs({"modern","xiv"}) do
        app.store("style",skin)
        for _, layout in ipairs({"cross","line"}) do
            app.store("xhbDoubleLayout",layout)
            for mode,key in pairs({L="mainL",R="mainR",WXL="topL",WXR="topR",LR="both",RL="both"}) do
                attributes["xiv-mode"] = mode
                bar.notify()
                view.queue("ACTIONBAR_SLOT_CHANGED")
                assert(not bar.lastError,bar.lastError)
                assert(names == 0, "Held bar requested a spell or item name")
                local group = view.groups[key]
                assert(group.lit and group:IsVisible())
                for _, cluster in ipairs(group.clusters) do
                    assert(cluster.guideFrame.shown == (app.setting("xhbGuide") and not view.geo.modern),
                        "Held button hints changed with legacy names")
                end
                for _,slot in ipairs(group.slots) do
                    if slot.filled then
                        assert(slot.icon.shown and slot.cooldown.numbers)
                        assert(slot.count.text == GetActionDisplayCount(slot.action))
                    end
                end
            end
        end
    end
    GetActionInfo, C_Item, C_Spell.GetSpellName = oldInfo, oldItem, oldName
    attributes["xiv-mode"], app.db().xhbHelp = oldMode, legacy
    view.refresh()
    print("PASS: legacy xhbHelp ignored on held bars, icons, counts and timers preserved")
end

-- The mouse must use the identity seen on the last rendered frame. Exercise
-- the actual cursor APIs through the slot scripts, including API exceptions.
do
    local oldHas, oldInfo, oldSay = HasAction, GetActionInfo, app.say
    local oldPickup, oldPlace, oldCursor = PickupAction, PlaceAction, GetCursorInfo
    local oldMode = attributes["xiv-mode"]
    attributes["xiv-mode"] = "L"
    view.refresh()
    local slot = view.groups.mainL.slots[1]
    local cursor, stored, warning = 35, 40
    function app.say(text) warning=text end
    function GetCursorInfo() if cursor then return "spell", cursor end end
    function HasAction(a)
        if a==slot.action then return stored ~= nil end
        return oldHas(a)
    end
    function GetActionInfo(a)
        if a==slot.action then
            if stored then return "spell", stored end
            return nil
        end
        return oldInfo(a)
    end
    function PickupAction(a) assert(a==slot.action) cursor, stored = stored, nil end
    function PlaceAction(a) assert(a==slot.action) cursor, stored = stored, cursor end
    view.refreshSlots()
    stored = 50
    slot.scripts.OnReceiveDrag(slot)
    assert(warning and stored==50 and cursor==35, "Overwrote stale mouse destination")
    warning=nil
    slot.scripts.OnClick(slot)
    assert(not warning and stored==35 and cursor==50)
    cursor=nil
    slot.scripts.OnDragStart(slot)
    assert(not warning and cursor==35 and not stored)
    function PlaceAction() error("Rejected placement") end
    slot.scripts.OnReceiveDrag(slot)
    assert(warning and cursor==35 and not stored)
    warning=nil
    function PlaceAction() end
    slot.scripts.OnReceiveDrag(slot)
    assert(warning and cursor==35 and not stored)
    HasAction, GetActionInfo, app.say = oldHas, oldInfo, oldSay
    PickupAction, PlaceAction, GetCursorInfo = oldPickup, oldPlace, oldCursor
    attributes["xiv-mode"] = oldMode
    view.refresh()
    print("PASS: mouse actions reject stale destinations and preserve the cursor on exceptions and silent no-ops")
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
    local function counts(visible, full, cooldown)
        local actions = full and visible or 0
        assert(reads.has == actions and reads.icon == actions and reads.info == actions, "Unexpected action reads")
        assert(reads.cooldown == (cooldown and visible or actions), "Both Starlight sweeps must share one read")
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
        counts(16,false,true)
        reset()
        if first then view.queue("ACTIONBAR_SLOT_CHANGED") end
        fire("SPELL_UPDATE_COOLDOWN")
        if not first then view.queue("ACTIONBAR_SLOT_CHANGED") end
        flush()
        counts(16,true)
    end
    local slot = view.groups.mainL.slots[1]
    assert(slot.cooldown.duration == slot.recast.duration and slot.cooldown.duration.id == slot.action)
    assert(slot.rangeKind == "spell" and slot.rangeID == slot.action)
    print("PASS: power and usability coalesce, full events win in either order, visible sweeps share one read")

    local writes, range, picked = 0, true, nil
    local vertex, unit = Frame.SetVertexColor, app.PartyNav.rangeUnit
    function slot.icon:SetVertexColor(...) writes=writes+1 vertex(self,...) end
    function C_ActionBar.IsActionInRange() return range end
    function app.PartyNav.rangeUnit() return picked end
    for i=1,4 do view.updateTints() end
    assert(writes==0, "Unchanged range tick rewrote tint")
    range=false
    view.updateTints()
    assert(writes==1 and slot.icon.vertex[2]==view.TINT_RANGE[2])
    picked="party1"
    view.updateTints()
    assert(writes==2, "New friendly target did not invalidate tint")
    range=true
    view.updateTints()
    assert(writes==3 and slot.icon.vertex[2]==1)
    view.refreshSlots()
    assert(writes==4, "Full icon refresh must reset tint")
    slot.icon.SetVertexColor, C_ActionBar.IsActionInRange, app.PartyNav.rangeUnit = nil, nil, unit
    print("PASS: unchanged tint writes skipped, range, soft target and icon changes invalidate cached color")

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

-- Next-swing spells can report their localized name as current while the
-- normal action state stays false. Rank IDs and spell macros share a queue.
do
    local oldClass, oldUnit, oldSecret = UnitClassBase, UnitClass, issecretvalue
    local oldAPI, oldInfo, oldAfter = C_ActionBar, GetActionInfo, C_Timer.After
    local oldName, oldCurrent, oldProc = C_Spell.GetSpellName, C_Spell.IsCurrentSpell, C_SpellActivationOverlay.IsSpellOverlayed
    local oldLook, oldStyle, oldMode = look, app.setting("style"), attributes["xiv-mode"]
    local oldTop, oldForms = app.setting("xhbShowTop"), app.setting("xhbForms")
    local class, queued, secret, reads = "WARRIOR", nil, {}, 0
    local names = {
        [78]="Frappe héroïque", [284]="Frappe héroïque", [845]="Enchaînement", [7369]="Enchaînement",
        [6807]="Mutiler", [6808]="Mutiler", [2973]="Attaque du raptor", [14260]="Attaque du raptor",
        [6603]="Attaque",
    }
    local function fire(event)
        for _, fn in ipairs(assert(app.handlers[event], event)) do fn(event) end
    end
    local function glowing(slot)
        local shown = slot.swingGlow and slot.swingGlow:IsShown()
        assert((slot.swingMark and slot.swingMark:IsShown()) == shown, "Swing marker and glow diverged")
        return shown
    end
    attributes["xiv-mode"], look = "none", "ellesmere"
    app.store("xhbShowTop",false)
    app.store("xhbForms",false)
    view.refresh()
    local strike, macro, cleave, attack = unpack(view.groups.mainL.slots)
    local actions = {
        [strike.action]={"spell",284}, [macro.action]={"macro",78,"spell"},
        [cleave.action]={"spell",7369}, [attack.action]={"spell",6603},
        [bar.routeSlot("lr",1)]={"spell",78}, [bar.routeSlot("wxl",5)]={"spell",284},
    }
    function UnitClassBase() return class end
    function UnitClass() return class, class end
    function issecretvalue(value) return value == secret end
    function C_Spell.GetSpellName(id) return names[id] end
    function C_Spell.IsCurrentSpell(name)
        if queued == secret then return secret end
        return name == names[6603] or (queued ~= nil and name == queued)
    end
    function C_SpellActivationOverlay.IsSpellOverlayed(id) return id == 284 end
    C_ActionBar = {
        HasAction=function(a) return actions[a] ~= nil end,
        IsCurrentAction=function(a) return a == attack.action end,
        IsAutoRepeatAction=function(a) return a == attack.action end,
    }
    function GetActionInfo(a) reads = reads + 1 return unpack(actions[a]) end
    fire("PLAYER_ENTERING_WORLD")
    for _, skin in ipairs({"modern","xiv"}) do
        app.store("style",skin)
        view.refresh()
        assert(not glowing(strike) and not glowing(attack), "Proc or autoattack faked a queued swing")
        queued = names[78]
        fire("ACTIONBAR_UPDATE_STATE")
        assert(glowing(strike) and glowing(macro) and not glowing(cleave), "Missing ranked or macro queue glow in "..skin)
        if skin=="modern" then assert(strike.edgeState=="proc") else assert(strike.ants:IsShown()) end
        fire("PLAYER_SWING")
        assert(glowing(strike), "An unrelated swing cleared the pending main-hand attack")
        queued = nil
        fire("ACTIONBAR_UPDATE_STATE")
        assert(not glowing(strike) and not glowing(macro), "Cancelling before the swing left an active marker")
        queued = names[78]
        fire("ACTIONBAR_UPDATE_STATE")
        assert(glowing(strike))
        queued = names[845]
        fire("ACTIONBAR_UPDATE_STATE")
        assert(not glowing(strike) and not glowing(macro) and glowing(cleave), "Replacing the queue left stale glows")

        local callback
        C_Timer.After = function(delay, fn)
            assert(delay==0 and not callback, "Duplicate swing refresh")
            callback = fn
        end
        queued, reads = nil, 0
        fire("PLAYER_SWING")
        fire("PLAYER_SWING")
        assert(callback, "Swing did not schedule a refresh")
        callback()
        assert(reads==0 and not glowing(cleave), "Swing must clear the queue without rereading action slots")
        callback, queued = nil, names[78]
        fire("PLAYER_SWING")
        fire("ACTIONBAR_UPDATE_STATE")
        assert(callback, "Requeue did not schedule a refresh")
        callback()
        assert(glowing(strike) and glowing(macro), "A quick requeue was lost in the swing refresh")

        -- Releasing the trigger synchronously refreshes slots before the
        -- game's new queue is readable. Keep just the deferred queue check.
        callback, queued, attributes["xiv-mode"] = nil, nil, "L"
        view.refresh()
        fire("ACTIONBAR_UPDATE_STATE")
        attributes["xiv-mode"] = "none"
        view.refresh()
        assert(callback and not glowing(strike))
        queued, reads = names[78], 0
        callback()
        assert(glowing(strike) and glowing(macro) and reads==0, "Trigger release dropped the settled queue check")
        C_Timer.After = oldAfter

        attributes["xiv-mode"] = "LR"
        view.refresh()
        local combo = view.groups.both.slots[1]
        assert(glowing(combo) and not strike.swingGlow:IsVisible())
        attributes["xiv-mode"] = "WXL"
        view.refresh()
        assert(glowing(view.groups.topL.slots[5]) and not combo.swingGlow:IsVisible())
        attributes["xiv-mode"], queued = "none", secret
        view.refresh()
        assert(not glowing(strike) and not glowing(macro), "Secret current state was treated as queued")
        queued = nil
    end
    for _, case in ipairs({{"DRUID",6807,6808},{"HUNTER",2973,14260},{"MAGE",78,284}}) do
        class, queued = case[1], names[case[2]]
        actions[strike.action], actions[macro.action] = {"spell",case[3]}, {"macro",case[2],"spell"}
        fire("PLAYER_ENTERING_WORLD")
        if class=="MAGE" then assert(not glowing(strike) and not glowing(macro))
        else assert(glowing(strike) and glowing(macro), "Missing queued swing for "..class) end
        actions[strike.action], actions[macro.action] = {"item",case[3]}, nil
        view.queue("ACTIONBAR_SLOT_CHANGED")
        assert(not glowing(strike) and not glowing(macro), "Replacing or clearing a spell retained its glow")
    end
    UnitClassBase, UnitClass, issecretvalue = oldClass, oldUnit, oldSecret
    C_ActionBar, GetActionInfo = oldAPI, oldInfo
    C_Spell.GetSpellName, C_Spell.IsCurrentSpell, C_SpellActivationOverlay.IsSpellOverlayed = oldName, oldCurrent, oldProc
    look, attributes["xiv-mode"] = oldLook, oldMode
    app.store("style",oldStyle)
    app.store("xhbShowTop",oldTop)
    fire("PLAYER_ENTERING_WORLD")
    app.store("xhbForms",oldForms)
    view.refresh()
    print("PASS: localized next-swing queues, ranks, macros, skins, trigger swaps, swing consumption and rapid requeue")
end

-- Exercise an unprotected visual with sparse sectors and a scaled slot.
do
    function Frame:EnableMouse(enabled) self.mouse=enabled end
    function Frame:EnableGamePadStick(on) self.capturesStick=on end
    assert(loadfile("AstraPad/SpellWheel.lua"))("AstraPad",app)
    local wheel = app.SpellWheel
    local demons = {id=77, title="Summon Demon", icon=3077, slots={
        [1]={spell=688,name="Imp",icon=301},
        [3]={spell=697,name="Voidwalker",icon=303},
    }}
    UIParent:SetScale(.6)
    app.store("xhbWXSeparate",true)
    app.store("xhbWX8",false)
    app.store("xhbShowTop",false)
    app.store("xhbDoubleLayout","cross")
    app.store("xhbXrossScale",70)
    for _,key in ipairs({"forever","blizzard","classic","ellesmere","xiv","forever"}) do
        look=key
        app.store("style",key=="xiv" and "xiv" or "modern")
        theme.refresh()
        for mode,group in pairs({L="mainL",R="mainR",WXL="topL",WXR="topR",LR="both",RL="both"}) do
            attributes["xiv-mode"]=mode
            view.refresh()
            local index = (mode=="WXL" or mode=="WXR") and 7 or 2
            local anchor = view.groups[group].slots[index]
            assert(view.slotForPress(index,mode)==anchor)
            local ratio = anchor:GetEffectiveScale()/UIParent:GetEffectiveScale()
            function anchor:GetCenter() return 360/ratio,300/ratio end
            assert(wheel.openVisual(demons,index,mode))
            local f = wheel.frame
            assert(f.parent==UIParent and not f.mouse and f.capturesStick)
            assert(f.scripts.OnGamepadStick(f,"Movement") and not f.scripts.OnGamepadStick(f,"Camera"))
            app.ClassWheels={current=function() return true end}
            assert(f.scripts.OnGamepadStick(f,"Camera"),"native wheel always has priority")
            app.ClassWheels=nil
            local p = f.points[1]
            assert(#f.points==1 and p[1]=="CENTER" and p[2]==UIParent and p[3]=="BOTTOMLEFT")
            assert(math.abs(p[4]-360)<.001 and math.abs(p[5]-300)<.001, "Wrong scaled anchor for "..mode)
            assert(f.shown and f.label.text=="Summon Demon" and f.hub.tex==3077)
            assert(wheel.owner==77 and not wheel.selected and not f.focus.shown)
            assert(not f.slots[2].shown and f.slots[3].shown)
            assert(f.slots[1].points[1][5]==60 and f.slots[3].points[1][4]==60)
            assert(f.slots[1].look==key)
            attributes["xiv-mode"]="none"
            view.refresh()
            function anchor:GetCenter() error("Anchor was sampled after trigger release") end
            local before=created
            wheel.highlight(3)
            assert(f.points[1]==p and wheel.selected==3 and f.focus.shown)
            assert(f.label.text=="Voidwalker" and f.hub.tex==303)
            assert(f.slots[3].scale>1 and f.slots[1].alpha<1)
            wheel.highlight(2)
            assert(not wheel.selected and not f.focus.shown and f.label.text=="Summon Demon")
            wheel.highlight(1)
            assert(f.label.text=="Imp" and f.hub.tex==301)
            wheel.highlight(nil)
            assert(not wheel.selected and not f.focus.shown and f.hub.tex==3077)
            assert(created==before)
            wheel.stop()
            assert(not f.shown and not wheel.owner and not wheel.selected)
            assert(not f.capturesStick and f.scripts.OnGamepadStick(f,"Camera"))
        end
    end
    local anchor = view.groups.mainL.slots[2]
    local ratio = anchor:GetEffectiveScale()/UIParent:GetEffectiveScale()
    local f = wheel.frame
    for _,y in ipairs({105,0,320}) do
        function anchor:GetCenter() return 420/ratio,y/ratio end
        assert(wheel.openVisual(demons,2,"L"))
        local scale = math.max(.70,math.min(1,y/(f.height/2)))
        assert(math.abs(f.scale-scale)<.001 and math.abs(f.points[1][4]*scale-420)<.001)
        assert(math.abs(f.points[1][5]*scale-math.max(y,scale*f.height/2))<.001)
        assert(f.nameplate.points[1][1]==(y<150 and "BOTTOM" or "TOP"),"Low bar label should flip above")
    end
    function anchor:GetCenter() return 100/ratio,300/ratio end
    assert(wheel.openVisual(demons,2,"L"))
    assert(math.abs(f.points[1][4]*f.scale-100)<.001 and math.abs(f.points[1][5]*f.scale-300)<.001)
    demons.slots[3].name=string.rep("x",50)
    wheel.highlight(3)
    assert(f.points[1][4]+f.nameplate.points[1][4]>=f.nameplate.width/2)
    assert(not wheel.openVisual({id=77,slots={}},2,"L") and not f.shown)
    assert(not wheel.openVisual(demons,2,"none") and not f.shown)
    function anchor:GetCenter() return nil,nil end
    assert(not wheel.openVisual(demons,2,"L") and not f.shown)
    print("PASS: scaled spell wheel in six modes, trigger release, edges, sparse directions and five looks")
    local header = {refs={},attrs={}}
    function header:SetFrameRef(k,v) self.refs[k]=v end
    function header:SetAttribute(k,v) self.attrs[k]=v end
    function Frame:SetFrameRef(k,v) self.refs=self.refs or {}; self.refs[k]=v end
    wheel.prepareCombat(header,demons)
    local secure = assert(header.refs["ap-combat-77"])
    assert(header.attrs["ap-combat-ready-77"] and not secure.shown)
    assert(secure.parent==UIParent and not secure.mouse)
    assert(secure.slots[1].shown and not secure.slots[2].shown and secure.slots[3].shown)
    assert(secure.title.text=="Summon Demon" and secure.refs["choice-1"].label.text=="Imp")
    assert(secure.refs["choice-3"]==secure.choices[3] and not secure.choices[3].shown)
    assert(secure.capture.capturesStick)
    wheel.combat=true
    assert(not secure.capture.scripts.OnGamepadStick(secure.capture,"Camera"))
    assert(secure.capture.scripts.OnGamepadStick(secure.capture,"Movement"))
    app.ClassWheels={current=function() return true end}
    assert(secure.capture.scripts.OnGamepadStick(secure.capture,"Camera"))
    app.ClassWheels=nil
    wheel.combat=nil
    local before=created
    demons.slots[3].name="Updated rank"
    wheel.prepareCombat(header,demons)
    assert(header.refs["ap-combat-77"]==secure and created==before)
    assert(secure.choices[3].label.text=="Updated rank")
    print("PASS: cached combat renderer paints learned sectors, reuses protected panels and preserves native stick priority")
end

local function checkClassGlyph(badge, cell)
    assert(badge and badge.shown and not badge.mouse)
    local glyph = badge.glyph
    assert(glyph.tex:find("Menu\\ClassGlyphs",1,true))
    local u,v = (cell-1)%4/4, math.floor((cell-1)/4)/2
    local uv = glyph.uv
    assert(uv[1]==u and uv[2]==u+.25 and uv[3]==v and uv[4]==v+.5, "Wrong class glyph "..cell)
end

-- Native class wheels use the launcher's center after WoW reapplies its own
-- anchors. Model screen insets here and leave real frame behavior to the client.
do
    AstraPadDB = {buttonHints="shapes",xhbShowTop=true,xhbDoubleLayout="line"}
    UIParent:SetScale(.7)
    UIParent:SetSize(1680,1080)
    local upper, left = 315,480
    function view.root:GetLeft() return left/self.scale end
    function view.root:GetTop() return upper/self.scale end
    local combat,writes = false,0
    function InCombatLockdown() return combat end
    function UnitClassBase() return "WARLOCK" end
    local function launcher(clamped)
        local f = new()
        f:SetSize(38,38)
        f.clamped,f.insets = clamped,{2,3,4,5}
        function f:GetClampRectInsets() return unpack(self.insets) end
        function f:IsClampedToScreen() return self.clamped end
        function f:SetClampedToScreen(v)
            assert(not combat,"changed protected button in combat")
            self.clamped = v
            writes = writes+1
        end
        function f:SetClampRectInsets(...)
            assert(not combat,"changed protected insets in combat")
            self.insets = {...}
            writes = writes+1
        end
        function f:open()
            -- A fresh center from the stock bar each press, near the bottom.
            local x,y=840,45
            if self.clamped then
                local l,r,t,b = unpack(self.insets)
                x = math.max(self.width/2-l,math.min(x,UIParent.width-r-self.width/2))
                y = math.max(self.height/2-b,math.min(y,UIParent.height-t-self.height/2))
            end
            return x,y
        end
        return f
    end
    local l,r=launcher(false),launcher(true)
    GamepadMainActionBarFrame = {PageUnit={LeftClassAction=l, RightClassAction=r}}
    local make,medals = CreateFrame,{}
    function CreateFrame(kind,name,parent,...)
        local f=make(kind,name,parent,...)
        if parent==view.main then medals[#medals+1]=f end
        return f
    end
    attributes["xiv-mode"]="none"
    view.preview,edit.active = false,false
    bar.lastError = nil
    assert(loadfile("AstraPad/ClassWheels.lua"))("AstraPad",app)
    view.refresh()
    assert(not bar.lastError,bar.lastError)
    assert(#medals==2 and medals[1].hint.text=="L1+L2" and medals[2].hint.text=="R1+R2")
    checkClassGlyph(medals[1],1)
    checkClassGlyph(medals[2],2)
    assert(medals[1].points[1][5]<0 and medals[2].points[1][5]<0,"fit between double-tap rows")
    assert(l.clamped and r.clamped and not next(l.scripts) and not next(r.scripts))
    assert(not next(l.points) and not next(r.points))
    local stable=writes
    view.refresh()
    assert(stable==writes and #medals==2,"no duplicate clamps or textures")
    local function checkBadgeSkin(key,missing)
        look = key
        app.store("style",key=="xiv" and "xiv" or "modern")
        theme.refresh()
        assert(not bar.lastError,bar.lastError)
        local masked = (key=="forever" or key=="blizzard") and not missing
        local native = masked or key=="classic"
        for i,f in ipairs(medals) do
            checkClassGlyph(f,i)
            assert(f.look==key and f.gloss.shown==(key=="xiv"))
            assert(f.edge.shown==(not native and key~="xiv"),"Double or missing badge edge")
            assert(f.skin.native==native and (f.skin.ring and f.skin.ring.shown or false)==native)
            local mask = key=="xiv" and f.mask or masked and f.skin.roundMask or nil
            assert(f.icon.mask==mask,"Stale class badge mask")
            if masked then assert(mask and f.skin.ring.height==f.height,"Stale badge size") end
            if key=="xiv" then
                assert(mask and mask.tex==view.MASK)
                color(f.hint,unpack(view.LABEL_COLOR))
            else
                color(f.hint,theme.accent())
                color(f.icon,theme.background())
            end
        end
    end
    local buttonSize = app.setting("xhbButton")
    for pass=1,2 do
        local initial = created
        for _,key in ipairs({"classic","blizzard","xiv","forever","ellesmere"}) do checkBadgeSkin(key) end
        if pass==2 then assert(created==initial,"Skin changes recreated class badge regions") end
    end
    local atlas = C_Texture.GetAtlasInfo
    C_Texture.GetAtlasInfo = function() return nil end
    checkBadgeSkin("forever",true)
    C_Texture.GetAtlasInfo = atlas
    app.store("xhbButton",28)
    checkBadgeSkin("blizzard")
    local small = medals[1].height
    app.store("xhbButton",64)
    checkBadgeSkin("blizzard")
    assert(medals[1].height>small)
    app.store("xhbButton",buttonSize)
    checkBadgeSkin("ellesmere")
    print("PASS: class badges follow all five hotbar looks, resize and fall back cleanly without a stock atlas")
    local legacy = app.db().xhbHelp
    app.db().xhbHelp = true
    for _,layout in ipairs({"line","cross"}) do
        app.store("xhbDoubleLayout",layout)
        for _,scale in ipairs({65,100,150}) do
            app.store("xhbScale",scale)
            app.store("xhbShowTop",true)
            view.refresh()
            local g,k = view.geo,view.root.scale
            local lx,ly = l:open()
            local rx,ry = r:open()
            assert(math.abs(lx-left-g.mainL[1]*k)<2 and math.abs(rx-left-g.mainR[1]*k)<2)
            assert(ly-100>upper and ry-100>upper,"wheel must clear the upper row")
            app.store("xhbShowTop",false)
            view.refresh()
            local _,lower=l:open()
            assert(lower < ly and lower-100>upper-g.mainTop*k,"hidden row releases space")
            attributes["xiv-mode"]="WXL"
            view.refresh()
            assert(medals[1].shown and medals[2].shown,"Old name settings must not hide class shortcuts")
            local _,raised=l:open()
            local _,right=r:open()
            assert(raised==ly and right==lower,"only the active double-tap side rises")
            attributes["xiv-mode"]="none"
        end
    end
    app.db().xhbHelp = legacy
    assert(not bar.lastError,bar.lastError)
    print("PASS: class wheels clear line and Xross rows, track each bank and reuse the native launchers")
    app.store("xhbScale",100)
    app.store("xhbShowTop",true)
    app.store("xhbWXSeparate",true)
    function view.tops.L:GetCenter() return left+view.geo.mainL[1],upper+35 end
    function view.tops.R:GetCenter() return 1590,upper+35 end
    view.refresh()
    local _,ay=l:open()
    local _,by=r:open()
    assert(ay-100>upper+35+view.geo.topHeight/2 and by-100<upper,"overlapping detached row")
    app.store("xhbWXSeparate",false)
    left,upper=-250,1030
    view.refresh()
    local x,y=l:open()
    assert(x>=100 and y>=100 and y+100<upper-view.geo.mainTop-view.geo.diamondH,"top-edge fallback")
    attributes["xiv-mode"]="PICK"
    view.refresh()
    assert(not medals[1].shown and not medals[2].shown,"clear shoulder panels")
    attributes["xiv-mode"]="none"
    r:Hide()
    view.refresh()
    assert(medals[1].shown and not medals[2].shown,"only available actions")
    r:Show()
    left,upper=480,315
    view.refresh()
    stable=writes
    combat=true
    upper=400
    view.refresh()
    assert(stable==writes and not bar.lastError,bar.lastError)
    combat=false
    app.ClassWheels.refresh()
    local _,adjusted=l:open()
    assert(writes>stable and adjusted-100>400,"deferred geometry")
    app.store("xhbClassWheels",false)
    view.refresh()
    assert(not medals[1].shown and not medals[2].shown)
    assert(not l.clamped and r.clamped and table.concat(l.insets,",")=="2,3,4,5" and table.concat(r.insets,",")=="2,3,4,5")
    assert(app.ClassWheels.status=="WoW default")
    app.store("xhbClassWheels",true)
    view.refresh()
    bar.enabled=false
    view.refresh()
    assert(not l.clamped and table.concat(r.insets,",")=="2,3,4,5" and not bar.lastError,bar.lastError)
    CreateFrame = make
    print("PASS: class wheel edge fallback, detached bars, combat deferral, native settings restored on opt-out and disable")
end

do
    local make = CreateFrame
    local badges
    function CreateFrame(kind,name,parent,...)
        local f = make(kind,name,parent,...)
        if parent == view.main then badges[#badges+1]=f end
        return f
    end
    for _,test in ipairs({{"HUNTER",3,4},{"DRUID",5},{"PALADIN",6},{"WARRIOR",nil,7},{"MAGE"}}) do
        function UnitClassBase() return test[1] end
        -- A client without the clamp API should still show the right marker.
        badges = {}
        GamepadMainActionBarFrame = {PageUnit={LeftClassAction=new(),RightClassAction=new()}}
        assert(loadfile("AstraPad/ClassWheels.lua"))("AstraPad",app)
        bar.enabled = true
        view.refresh()
        assert(not bar.lastError,bar.lastError)
        local n = 0
        for side,chord in ipairs({"L1+L2","R1+R2"}) do
            if test[side+1] then
                n = n+1
                checkClassGlyph(badges[n],test[side+1])
                assert(badges[n].hint.text==chord)
                assert(app.ClassWheels.status:find("Icons only"))
            end
        end
        assert(#badges==n,"Unexpected class badge for "..test[1])
        bar.enabled=false
        view.refresh()
    end
    CreateFrame = make
    print("PASS: class-specific shortcuts, unsupported classes and safe fallback with no clamp API")
end

-- Read-only observations from native pet wheels, including the case where
-- the game waits for a centered right stick. No Blizzard code is called.
do
    local x,y=0,.8
    local last
    app.say=function(text) last=text end
    C_CVar={GetCVar=function(name) assert(name=="GamePadStickAxisButtons"); return "0" end}
    C_GamePad={
        StickIndexToConfigName=function(i) return i==0 and "Movement" or "Camera" end,
        GetDeviceMappedState=function()
            return {stickCount=2,sticks={{x=1,y=0},{x=x,y=y}}}
        end,
    }
    inputBindingAxisListener={right={waitForCentering=true}}
    local commands,spells=new(),new()
    commands.SelectionIndicator=new()
    spells.SelectionIndicator=new()
    commands.SelectionIndicator:Hide()
    spells:Hide()
    GamepadPetActionFlyout,GamepadPetSpellFlyout=commands,spells
    local wheels=app.ClassWheels
    assert(wheels.current()==commands)
    wheels.observe()
    wheels.report()
    assert(last:find("Pet commands") and last:find("80%%") and last:find("waiting for stick center"),last)
    y=0
    inputBindingAxisListener.right.waitForCentering=nil
    wheels.observe()
    commands:Hide()
    wheels.observe()
    wheels.report()
    assert(last:find("centered, no highlight"),last)
    x,y=.6,.8
    spells:Show()
    assert(wheels.current()==spells)
    wheels.observe()
    spells:Hide()
    wheels.observe()
    wheels.report()
    assert(last:find("Pet abilities") and last:find("100%%") and last:find("highlight seen"),last)
    assert(not wheels.current() and not next(commands.scripts) and not next(spells.scripts))
    print("PASS: native pet command and spell diagnostics retain movement, centering and highlight state")
end
