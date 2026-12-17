local _, xiv = ...

local controls = {}
xiv.Controls = controls

local actions = xiv.Actions
local SHAPES = actions.SHAPES

controls.SEP = "+"
controls.CELLS = 2
controls.TRIGGER = "TRIGGER"
controls.L1 = "PADLSHOULDER"
controls.R1 = "PADRSHOULDER"
controls.LAYER = "PADLSHOULDER+PADRSHOULDER"
controls.HOLD_RANK = { PADLSHOULDER = 1, PADRSHOULDER = 2, TRIGGER = 3, PADBACK = 4, PADFORWARD = 5 }
controls.STICKS = { PADRSTICKVERTICAL = true }
controls.TRIGGERS = { PADLTRIGGER = true, PADRTRIGGER = true }
controls.AXES = { PADRSTICKUP = "PADRSTICKVERTICAL", PADRSTICKDOWN = "PADRSTICKVERTICAL" }
controls.PREFIX = "bind_"
controls.DOER = "AstraPadDo_"
controls.UNSET = "Not Assigned"

-- Start, A and camera keep their native jobs outside the shoulder shortcuts.
local preset = {
    xhbLeft = "PADLTRIGGER", xhbRight = "PADRTRIGGER", setPick = "PADRSHOULDER",
    dutyAction = "TRIGGER+PADRSTICK", editHotbar = "TRIGGER+PADBACK",
    nextEnemy = "PADRSHOULDER|TRIGGER+PADRSHOULDER", prevEnemy = "TRIGGER+PADLSHOULDER",
    navUp = "PADDUP", navDown = "PADDDOWN", navLeft = "PADDLEFT", navRight = "PADDRIGHT",
    navCancel = "PAD2", navConfirm = "",
}

function controls.value(key)
    return preset[key] or ""
end

function controls.cells(key)
    local list = {}
    for part in (controls.value(key) .. "|"):gmatch("([^|]*)|") do
        list[#list + 1] = part
    end
    for index = 1, controls.CELLS do
        list[index] = list[index] or ""
    end
    return list
end

function controls.isPad(chord)
    return string.find(chord, "^PAD") ~= nil or string.find(chord, "^TRIGGER") ~= nil
end

function controls.split(chord)
    local holds = {}
    for part in string.gmatch(chord, "[^+]+") do
        holds[#holds + 1] = part
    end
    local key = table.remove(holds)
    return holds, key
end

function controls.keyOf(chord)
    local _, key = controls.split(chord)
    return key
end

function controls.padKey(action)
    for _, chord in ipairs(controls.cells(action.key)) do
        if chord ~= "" and controls.supported(action, chord) then
            if action.shape == SHAPES.trigger then
                return controls.keyOf(chord)
            end
            return chord
        end
    end
    if action.required then
        return preset[action.key]
    end
    return ""
end

function controls.isGeneric(action)
    return action.pad == nil and action.shape == nil
end

function controls.supported(action, chord)
    if chord == "" then
        return true
    end
    if not controls.isPad(chord) then
        return action.shape == nil or action.shape == SHAPES.key
    end
    local holds, key = controls.split(chord)
    local together = table.concat(holds, controls.SEP)
    if action.shape == SHAPES.stick then
        return (together == controls.LAYER or together == controls.L1) and controls.STICKS[key] == true
    end
    if controls.STICKS[key] then
        return false
    end
    if action.shape == SHAPES.trigger then
        return together == controls.TRIGGER
    end
    if action.shape == SHAPES.hold then
        return together == "" and not xiv.Pad.isSlotKey(key)
    end
    if action.shape then
        return together == ""
    end
    if together == "" then
        return key ~= xiv.Pad.LEFT_TRIGGER and key ~= xiv.Pad.RIGHT_TRIGGER
    end
    if together == controls.TRIGGER then
        return not xiv.Pad.isSlotKey(key) and key ~= xiv.Pad.LEFT_TRIGGER and key ~= xiv.Pad.RIGHT_TRIGGER
    end
    if together == controls.L1 then
        return key ~= xiv.Pad.LEFT_TRIGGER and key ~= xiv.Pad.RIGHT_TRIGGER
    end
    return together == controls.LAYER and key ~= controls.L1 and key ~= controls.R1
end

function controls.chords()
    local list = {}
    for _, action in ipairs(actions.LIST) do
        for _, chord in ipairs(controls.cells(action.key)) do
            if chord ~= "" and controls.supported(action, chord) then
                local holds, key = controls.split(chord)
                list[#list + 1] = { action = action, chord = chord, holds = table.concat(holds, controls.SEP), key = key }
            end
        end
    end
    return list
end

function controls.doerName(action)
    return controls.DOER .. action.key
end

function controls.click(action)
    if action.click then
        return action.click
    end
    if action.button then
        return action.button
    end
    if action.target then
        local frame = action.target()
        return frame and frame:GetName()
    end
    if action.macro or action.item or action.run or action.settings then
        return controls.doerName(action)
    end
    return nil
end

function controls.route(action)
    if action.command then
        return "command", action.command
    end
    if action.binding then
        return "command", action.binding
    end
    local target = controls.click(action)
    if target then
        return "click", target
    end
    return nil
end

function controls.tapText(action)
    if action.tap then
        return action.tap
    end
    if action.macro then
        return actions.macroText(action)
    end
    local target = controls.click(action)
    return target and "/click " .. target
end

function controls.tapOf(button)
    for _, action in ipairs(actions.LIST) do
        if controls.isGeneric(action) then
            for _, cell in ipairs(controls.cells(action.key)) do
                if cell == button then
                    return action
                end
            end
        end
    end
    return nil
end

function controls.generic(holds)
    local list = {}
    for _, entry in ipairs(controls.chords()) do
        if entry.holds == holds and controls.isGeneric(entry.action) then
            list[#list + 1] = entry
        end
    end
    return list
end

