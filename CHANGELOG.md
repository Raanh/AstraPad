# AstraPad 0.5.3

- Put a spell group such as **Summon Demon** on the crossbar to open the Star Compass spell wheel over that slot. It matches your crossbar and shrinks near screen edges. Individual spells still cast directly.
- Point the right stick at a spell and release to cast. If the wheel stays open in combat, press **Cross / A** to confirm. You can also cycle through spells with the D-pad. **Circle / B** cancels.
- Added seven shortcut icons for Warlocks, Hunters, Druids, Paladins and Warriors. Their frames follow the active EllesmereUI action bar look or AstraPad’s Starlight style.
- Moved WoW’s native wheels above the visible crossbar rows. Choose **Hotbar → Class wheels → WoW default** to restore the stock layout.
- Fixed right-stick selection on the native pet wheels. They take priority over shoulder zoom and the Summon Demon wheel. Use `/apad wheel` to check the last stick movement and highlight.

## AstraPad 0.5.2

## UI fixes and changes

- Fixed double borders on WoW Forever, Blizzard and Classic buttons in the cross hotbar and slot editor. Empty slots and active highlights now follow the button frame.
- Made the eight-set picker 20% smaller and removed its background box. Hold R1 or RB to see it just above the cross hotbar.
- Hold L1 + R1 or LB + RB for a compact row showing Bags and Quest map with icons for your controller. On PlayStation, look for Circle and Square. The upper-left AstraPad guide still shows the full shortcut list, including Tracker and Zoom.
- Both panels move up when they need extra room to clear the double-tap bars. Your bindings and saved layouts stay the same.

## AstraPad 0.5.1

- In a party, hold LB or L1 and press ↑ or ↓ to target players in the order shown. Use LB + → to confirm a soft target and LB + ← to return to your previous target. Bare ↑ and ↓ still select an ally for repeated heals.
- **Party → A to confirm target** adds a second way to confirm a real selection. It starts off. B clears the selection, and A keeps its usual action when there is no selection. LB + A still targets yourself on the standard layout.
- The new upper-left guide shows the controls available for targeting, sets, shortcuts, trigger combinations and the spellbook. **Layout → Gamepad guide** offers AstraPad, WoW or Off. The same choices are available through `/apad guide on`, `/apad guide wow` and `/apad guide off`.

## AstraPad 0.5.0

- Choose **Group order**, **Tank first** or **Me first** under **Party**. The first D-pad press selects the first visible row. Your current selection stays with its unit when you reorder the list. Role changes during a fight take effect after combat.
- Adjust frame width, height and the gap between rows independently of overall party scale. Both visual styles resize the health and power bars, cast bar, selection outline and clickable area together. Existing layouts keep their original dimensions and spacing.
- Moved the compact selection outline above the health bar and shields so your own selection stays visible with EllesmereUI. Starlight keeps its framed artwork.
- The AddOns panel fits each tab separately so the longer Party list leaves the other tabs at their usual size.

## AstraPad 0.4.2

- Reconnecting or switching gamepads now refreshes both trigger and shoulder mappings even with manual controller labels. Protected changes wait for combat to end.
- Direct helpful spells and items now check range against the teammate selected with the D-pad. Attacks and macros keep their normal targeting. The casting controls stay the same.
- Starlight now honors **Health color** and **Soft target outline**. Party buffs and debuffs grow to the left when the right edge would clip them, including in the layout preview.
- Power and usability changes update the colors of visible buttons. Hidden buttons refresh when revealed, hidden proc effects stop animating and the two Starlight cooldown layers share a single reading.
- Slot changes in one frame share one set scan. Disabled logging skips diagnostic work. Changing visual style or controller labels redraws the active menu once.

## AstraPad 0.4.1

- The compass starts at 65% and sits just above center to leave room for the hotbar. Only the menu area dims and captures mouse input.
- Adjust **Layout → Menu size** from 50% to 100% for each character. Hotbar and party sizes remain independent.

## AstraPad 0.4.0

- Replaced the standalone controller menu with **Star Compass**. Bronze spokes, five line icons and a gold highlight mark the selected category. A translucent backdrop keeps the game world visible.
- Added a seven-row list with scrolling, clickable prompts and gamepad-specific trigger and shoulder labels. The mouse wheel moves through settings in the compass. Use the arrows to change values.
- Kept the compact AddOns page, layout mover, input bindings and per-character settings. The compass hides when you reposition a frame or enter combat.

## AstraPad 0.3.2

- Added **Hotbar → Controller labels** to the controller and AddOns menus. Choose Auto, Xbox, PlayStation, Nintendo or Generic. Auto is the default. The other choices persist per character.
- Added four original position markers for generic gamepads. Updated hotbar hints, the eight-set picker, shortcuts, editing prompts, menus, movement controls, help and status text to follow the selected layout.
- Refresh labels after device changes without changing spell slots or bindings. Manual overrides remain in place when a controller reconnects.

## AstraPad 0.3.1

- Added a direct settings shortcut to the rightmost Start menu page. The icon uses a free lower segment and reserves Questie Forever Gamepad's first empty slot.
- Enabled automatic form switching by default. Existing set assignments carry over. Characters that used the old implicit off default can opt out in `/apad forms`.
- Moved the minimap icon to a layer that avoids competing collectors. Added location and wheel diagnostics to `/apad status`.
- Kept B bound through release. B now returns to the AddOns page when the controller menu was opened from there.

## AstraPad 0.3.0

Local test build for WoW Forever.

- Removed the bundled third-party textures and fonts. Added 19 original textures for controller hints, button frames, cooldowns, party selection, portraits, status effects and the editor. The original AstraPad logo remains.
- Added **Starlight** as the framed look. The default flat theme works by itself and follows EllesmereUI when available. Text uses WoW's fonts when a skin font is unavailable.
- Added **Forms** in both settings menus and `/apad forms`. Per-character mappings for four bonus pages and Stealth or Prowl are opt-in. The manual set survives temporary changes.
- Added form page, manual set and active set diagnostics to `/apad status`. Fixed held trigger routing for relative set changes. Preserved double-tap assignments, compact spacing, party selection and spell editing.
- Retry a missed trigger release after combat lockdown ends. The unmodified X button stays with WoW during ordinary play.

Upgrade with a clean addon folder. See the [player guide](AstraPad/README.md) for the controls and the [test plan](README.md#in-game-test-plan) for checks that require the game client.
