# AstraPad 1.0.2

- Prepared spell groups can open in combat, including Hunter Aspects and other flyouts. Point the right stick or cycle with the D-pad and confirm with Cross / A; Circle / B cancels. No controller configuration changes during combat. Native class and pet wheels keep their own controls.
- Combat entry/exit, stale slots and missing visible selections close the wheel without casting. Out-of-combat stick-release behavior is unchanged.

## AstraPad 1.0.1

- **Queued attacks now glow gold.** When you queue Heroic Strike, Cleave, Maul or Raptor Strike, a short gold line also appears at the top of the icon. Both marks stay visible until the attack fires or you cancel it.
- The indicator follows the spell across hotbar sets and trigger combinations. If you replace Heroic Strike with Cleave, the glow moves to Cleave.

## AstraPad 1.0.0

AstraPad’s first stable release brings a controller cross hotbar and persistent party targeting to WoW Forever. Use the D-pad to select an ally, cast several heals on them and keep the boss targeted.

### Changes since 0.5.3 Beta

- **Party frames** now have a stronger selection outline and an optional square layout. Switch back to rows to restore your previous dimensions.
- **Healers** can show their own heals over time alongside debuffs WoW identifies as dispellable. In `/apad frames`, choose **Status effects → All**, **Buffs → My HoTs** and **Debuffs → I can dispel**.
- **Controller recovery** returns Jump and Interact after trigger combinations, including after Stealth. Disconnecting the controller cancels the set picker.
- **Targeting and editing** recheck the selected ally and action slots before use. If the party changes during combat and the outline clears, select your ally again with the D-pad.
- **Summon Demon** opens outside combat and closes without casting if combat starts. Bind individual summons for fights. WoW’s native class and pet shortcuts remain available.
- **The cross hotbar** hides spell and item names during play. The slot editor still shows them. Party frames now skip redundant health and aura updates.

### Getting started

Enable WoW’s Gamepad interface and disable XIV Forever and its Menus module. EllesmereUI is optional. Open `/apad` for settings or try `/apad test` while solo. Existing AstraPad settings and action slots carry over.

## AstraPad 0.6.1

- Made the D-pad selection easier to see on EllesmereUI party frames. A thicker outline with a dark inner edge stays visible when a teammate fades out of range. A separate stripe marks a teammate who is also your current target.
- Added **Frame shape → Square** under `/apad frames`. Squares start at 84 × 84 and keep your party order. Switching back to **Rows** restores your previous width and height.
- Added independent **Buffs** and **Debuffs** filters. To see your healing over time alongside effects you can remove, choose **Status effects → All**, **Buffs → My HoTs** and **Debuffs → I can dispel**. Existing characters keep their previous settings.

## AstraPad 0.6.0

- Fixed a test build error that stopped face buttons from casting spells on the normal and double-tap bars. Direct spells now use the active button without passing it between handlers.
- Fixed a stuck L2 → R2 or R2 → L2 bar after Stealth and R1 targeting. Releasing both triggers returns Jump and Interact to WoW even if the trigger modifiers clear late.
- Face buttons now return directly to WoW’s normal gamepad buttons when a held bar closes. The last line of `/apad status` shows the current mode, native page and bindings for Cross/A and Square/X.
- Quick enemy cycles and the extra action button no longer count as the first tap of a double trigger. A late modifier release can now free the face buttons during combat. Losing the controller while picking a set cancels the picker.
- Rapid trigger changes now use the same slot for the spell and its target. If a selected teammate leaves or the party refreshes during combat, check the outline and reselect with the D-pad. AstraPad cancels the next direct heal or helpful item if the selection expired.
- The custom **Summon Demon** wheel closes on combat entry and opens only outside combat. Bind individual summons for use during fights. Native class and pet shortcuts stay available. A missing display, interrupted selection or changed slot cancels the wheel. Cross / A confirms the highlighted choice after a D-pad step.
- Removed spell and item names above the crossbar and the matching Hotbar toggle. The slot editor still shows the selected name.
- Editing now checks the source and destination again before changing a slot. If an edit fails, check the message and your cursor before retrying.
- Combined repeated party and spell updates, skipped hidden health reads and unchanged icon colors, and reduced the work needed to enter and leave the editor. Existing settings, layouts and action slots carry over.

## AstraPad 0.5.3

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
