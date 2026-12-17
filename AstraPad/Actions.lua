local _, xiv = ...

local actions = {}
xiv.Actions = actions

actions.SHAPES = {
    any = "any",
    hold = "hold",
    button = "button",
    key = "key",
    trigger = "trigger",
    stick = "stick",
}

local function cycle(command)
    return function() return xiv.Keybinds.cycle(command) end
end

actions.LIST = {
    { key = "nextEnemy", tab = "targeting", label = "Next Enemy", macro = cycle("/targetenemy"),
        help = "Cycle through enemies, nearest first." },
    { key = "prevEnemy", tab = "targeting", label = "Previous Enemy", macro = cycle("/targetenemy 1"),
        help = "Cycle back through enemies, farthest first." },
    { key = "navUp", tab = "targeting", label = "Party List Up", pad = "NAV_UP", shape = actions.SHAPES.button,
        help = "Cycles up through the party list. With the Healer D-pad, moves to the frame above." },
    { key = "navDown", tab = "targeting", label = "Party List Down", pad = "NAV_DOWN", shape = actions.SHAPES.button,
        help = "Cycles down through the party list. With the Healer D-pad, moves to the frame below." },
    { key = "navLeft", tab = "targeting", label = "Target Cursor Left", pad = "NAV_LEFT", shape = actions.SHAPES.button,
        help = "Cycles back through enemies. With the Healer D-pad, moves to the frame on the left." },
    { key = "navRight", tab = "targeting", label = "Target Cursor Right", pad = "NAV_RIGHT", shape = actions.SHAPES.button,
        help = "Cycles forward through enemies. With the Healer D-pad, moves to the frame on the right." },
    { key = "navMod", tab = "targeting", label = "Cycle through Alliance List", pad = "NAV_MOD", shape = actions.SHAPES.hold,
        help = "In a raid, hold it and press Target Cursor Left or Right to cycle through the other groups." },
    { key = "navConfirm", tab = "targeting", label = "Confirm Target Circle", pad = "NAV_CONFIRM", shape = actions.SHAPES.button,
        help = "Makes the party member in the target circle your target. Otherwise the button does its usual job." },
    { key = "navCancel", tab = "targeting", label = "Clear Target Circle", pad = "NAV_CANCEL", shape = actions.SHAPES.button,
        help = "Clears the target circle. Otherwise the button does its usual job." },
    { key = "navNext", tab = "targeting", label = "Flick to Next Enemy", pad = "NAV_NEXT", shape = actions.SHAPES.button,
        help = "With the Healer D-pad, a quick flick cycles forward through enemies." },
    { key = "navPrev", tab = "targeting", label = "Flick to Previous Enemy", pad = "NAV_PREV", shape = actions.SHAPES.button,
        help = "With the Healer D-pad, a quick flick cycles back through enemies." },
    { key = "xhbLeft", tab = "hotbar", required = true, label = "Highlight Left Hotbar", pad = "LEFT_TRIGGER", shape = actions.SHAPES.hold,
        help = "Brings up the left side of the cross hotbar." },
    { key = "xhbRight", tab = "hotbar", required = true, label = "Highlight Right Hotbar", pad = "RIGHT_TRIGGER", shape = actions.SHAPES.hold,
        help = "Brings up the right side of the cross hotbar." },
    { key = "setPick", tab = "hotbar", label = "Change Hotbar Set", pad = "SET_KEY", shape = actions.SHAPES.hold,
        help = "Hold and press a button to pick a set." },
    { key = "setNext", tab = "hotbar", label = "Next Hotbar Set", click = "AstraPadSetNext",
        help = "Step to your next set. On the Change Hotbar Set button, a tap does it and a hold still picks a set." },
    { key = "setPrev", tab = "hotbar", label = "Previous Hotbar Set", click = "AstraPadSetPrev",
        help = "Step back to your previous set." },
    { key = "dutyAction", tab = "hotbar", label = "Duty Action", pad = "DUTY_KEY", shape = actions.SHAPES.trigger,
        help = "While you hold a trigger, uses the extra action." },
    { key = "editHotbar", tab = "hotbar", label = "Edit Hotbar", pad = "EDIT_KEY", shape = actions.SHAPES.trigger,
        help = "While you hold a trigger, starts or ends edit mode." },
}

actions.byKey = {}
for _, action in ipairs(actions.LIST) do
    assert(actions.byKey[action.key] == nil, action.key)
    actions.byKey[action.key] = action
end

function actions.get(key)
    local action = actions.byKey[key]
    assert(action, key)
    return action
end

function actions.macroText(action)
    if type(action.macro) == "function" then
        return action.macro()
    end
    return action.macro
end
