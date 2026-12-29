# AstraPad 1.0.1

A standalone controller hotbar for WoW Forever. Keep an enemy targeted, select an ally with the D-pad and cast repeated direct heals on that ally. The main hotbar has eight sets, two configurable double taps and two ordered trigger combinations.

## Installation

1. Close the game. For an upgrade, move the previous AstraPad folder outside AddOns and back up your character’s AstraPad SavedVariables. Extract the single **AstraPad** folder to `_forever_/Interface/AddOns/`. Check that `AstraPad/AstraPad.toc` is directly inside AddOns. A clean folder keeps retired textures and fonts out of the installation.
2. Enable AstraPad and WoW's **Gamepad** interface for this character. Disable other addons that take over the controller, including XIV Forever and its Menus module. No companion addon or media pack is required.
3. EllesmereUI is optional. Disable its Raid & Party Frames module if you want to avoid duplicate party lists. Open the game and run `/apad status` to check the version, active set and slot storage.

Existing AstraPad settings and action slots carry over. The framed style now uses original **Starlight** artwork. Credits and license details are in [NOTICE.md](NOTICE.md).

## Controller labels

Open **Hotbar → Controller labels** through `/apad hotbar` or **Options → AddOns → AstraPad**. **Auto** shows the currently selected layout in parentheses. Choose a manual layout when your controller or Steam Input reports different labels. The choice is saved per character and affects AstraPad's prompts and icons only. WoW's bindings and the actions in your slots stay the same.

| Layout | Bottom · right · left · top | Shoulders | Triggers |
|---|---|---|---|
| Xbox / Steam Deck | A · B · X · Y | LB / RB | LT / RT |
| PlayStation | Cross · Circle · Square · Triangle | L1 / R1 | L2 / R2 |
| Nintendo | B · A · Y · X | L / R | ZL / ZR |
| Generic | South · East · West · North | LB / RB | LT / RT |

Generic highlights a dot for the physical position of each face button. Nintendo assumes the normal physical diamond with B at the bottom. If your controller software swaps the positions, choose the matching layout. Auto uses the label style and device name available from WoW. It keeps the last known layout during a temporary disconnect and falls back to Xbox if no controller information is available at startup. Automatic updates during combat wait until combat ends. Check `/apad status` for the current layout.

## Options

**Star Compass** opens with `/apad`. The five icons switch between Hotbar, Triggers, Party, Layout and Forms. The gold segment marks your current page. The star in the settings list marks the selected row. Up and down scroll through longer pages. Move past the end to wrap to the first row.

Open **Layout → Menu size** with `/apad layout` to resize the compass from 50% to 100% in 5% steps. The initial size is 65%. Press Y on this row to restore the default on Xbox. Each character keeps their own setting, separate from the hotbar and party frames.

With a mouse, click a compass icon to change pages. Scroll the wheel to select rows without changing values. Click a row to advance its value or use the gold arrows on the selected row to adjust it in either direction. The small arrows above and below the list reveal more settings. Click **Close** or press Escape to leave the menu.

Press **Start**, switch to the rightmost page with **RB / R1**, point the stick at **AstraPad**, then release it to center. The shortcut prefers the bottom wedge. If that spot belongs to WoW or Questie Forever Gamepad, look for a free lower diagonal. When all three are occupied, use `/apad`. Combat suspends the shortcut.

Open **Options → AddOns → AstraPad** to change the same character settings on an embedded page. If you request a move or the controller menu, close Options normally to start. Switching categories cancels that request. You can also use the **controller and star** icon on the minimap or the addon compartment. Left-click for the controller menu or right-click for Triggers. Drag the minimap icon to move it. **Layout → Minimap button** or `/apad minimap` hides or restores it.

With EllesmereUI, look for the icon on the minimap rim. OneForAll can move it to its collector bar. Run `/apad status` for the detected location. When you enter the controller menu from the AddOns page, B returns there. Opening directly from Start, the minimap or chat lets B return to play.

Type **`/apad`** out of combat. With the controller, hold LT or RT, press Back/View to enter the slot editor, release both buttons and press **Y** before selecting a slot. Use **LB/RB** to switch tabs, **↑/↓** to select a row and **←/→** to change its value. **A** chooses, **Y** restores the selected setting and **B** backs out. Changes apply immediately for this character. Combat closes the menu.

- **Hotbar** (`/apad hotbar`) automatically selects **Follow EUI** if EllesmereUI provides a style. The hotbar, spell editor, embedded settings and party frames take their styling cues from EllesmereUI Style, WoW Forever, Blizzard Style or Classic WoW UI. The compass keeps its bronze finish across skins. Its caption and `/apad status` show the current look. For mixed profiles the hotbar and editor follow Action Bars. The party list follows Raid & Party Frames, falling back to Unit Frames if disabled. Follow EllesmereUI's reload prompt after a full style change. Without EllesmereUI the default is called **AstraPad**. Choose **Starlight** for illuminated frames and controller glyphs.
- **Triggers** (`/apad triggers`) offers **Double-tap layout → Single line** (default) or **Xross** (diamonds). It changes both upper bars independently of the visual style. The layout and visual style leave your actions and trigger assignments intact. The four input rows assign double LT, double RT, LT then RT and RT then LT independently. Choose Left or Right from sets 1–8 or either extra bar. Two inputs pointing to the same bar share its spells. You can also adjust the double-tap window, limit double taps to face buttons or return after one action.
- **Party** (`/apad frames`) adjusts health, power, role icons, casts, status effects, row spacing and the soft target outline. Health and selection colors work in Starlight too. If the effects would run past the right edge, they appear on the left of the party list. Party and Layout show sample teammates when solo.
- **Layout** (`/apad layout`) moves or scales the hotbar and party frames independently. Choose **Move hotbar** or **Move party frames**. Move with the D-pad and resize with **LB/RB** from 60% to 180%. **X** toggles fine adjustment. You can also drag the frame and use the mouse wheel. **A** keeps the change, **B** undoes this move and **Y** restores that frame's default layout. If combat starts, the latest position stays in effect. **Reset layout** restores both frames after confirmation and preserves your trigger choices.

**Compact hotbar.** Both skins use the same compact diamond spacing. The trigger labels sit between the diamonds, and the set number and shoulder hint sit below the main bar.

- **Layout → Xross size** scales both upper diamonds from 60% to 100% of the main button size. The default is 85%.
- **Layout → Xross spread** moves the upper groups outward. The default is 105. Lower the value for a closer fit. Both controls leave the single-line row and action slots alone.
- For one upper diamond per trigger, use **Triggers → Double-tap buttons → Face only**. Switching to Face only keeps the outer diamond in place on both sides. All eight remains the default. Face only excludes D-pad actions from the double taps while keeping the slots intact.

**Hotbar icons** show stack counts, cooldowns and optional button hints. The slot editor shows the name of the selected spell or item.

## Upper-left gamepad guide

The four rows change with your controls. Select an ally to see how to confirm or cancel. Hold LB for party targeting, RB for the eight sets, both shoulders for shortcuts, or a trigger for double taps and ordered combinations. An arrow between triggers means hold the first, then add the second. The spellbook shows how to assign spells and open the editor. Menus and the editor have their own prompts.

Open **Layout → Gamepad guide** with `/apad layout`. **AstraPad** is on by default. **WoW** restores the game's saved legend preference. **Off** hides both. The addon uses a temporary override. If WoW cannot provide it, AstraPad leaves the native legend alone and places its own guide below it. Use `/apad status` to check the mode or `/apad help` for the controller reference in chat.

## Stealth, forms and stances

Open **Forms** with `/apad forms`. Automatic switching is on by default for each character. Turn it off to keep manual switching. The switch affects the main LT and RT sides. Your double taps and ordered trigger assignments stay in place.

- **Form pages 1–4** are WoW's bonus pages. They initially select sets 5–8 in order. Choose **Manual** for any page that should keep your regular set. A page number can differ from the position of a stance button. Use `/apad status` in a stance to see the current page.
- **Stealth / Prowl** initially follows the active page. Choose a set here to override the form page while stealthed. For example, assign page 1 to set 2, page 3 to set 3 and Stealth to set 6. A druid can switch from Cat to Prowl and back, then use Bear and finally return to the manual set.
- **R1** lets you override the temporary set. Your new manual choice lasts until the next mapped change and is the set you return to upon leaving the form. Travel forms without a bonus page use the manual set.
- **Check the destination before editing.** Sets 4–8 share keyboard action slots. Changing form only selects existing actions. Editing a shared slot changes it on the keyboard bars too.

## Spellbook and hotbar editing

Open the spellbook in Gamepad mode with the triggers released and the hotbar unlocked.

- **X** assigns the highlighted spell. Hold a trigger and press the destination button. If the slot is occupied, release the triggers, select Yes with Left and press A to replace it. B cancels the confirmation.
- **Y** opens AstraPad's slot editor. Press the source combination, then the destination combination. An empty destination moves the action. An occupied destination swaps the two. For example, choose LT + Y, release, then RT + X. B cancels the source selection. With no source selected, B returns to the spellbook.
- **Back/View** exits editing. Outside the spellbook, hold a trigger and press Back/View to open the same editor. Choose an occupied slot twice to request removal. The confirmation defaults to No.

For a first test, open with Y and back out with B before moving any spells. Changes to WoW slots persist after disabling the addon. Check `/apad status` before editing sets 4–8.

If a selected slot changes before you confirm, AstraPad cancels the edit. If placement fails, check both slots and the cursor. Return any held action to a safe empty slot before retrying.

## Solo test

Type `/apad test` while solo and out of combat. With triggers released, tap down twice. Selection should move from you to the first sample teammate. Try up, down and B. Repeat the command to close the preview. Sample rows do not receive real spells.

## Party layout and selection

Open `/apad frames` or **Options → AddOns → AstraPad → Party**. These options are saved for the current character.

| Party order | First selection and navigation order |
|---|---|
| **Group order** (default) | You, then teammates in WoW group order |
| **Tank first** | Tanks, healers, then DPS. Your row follows your assigned role. |
| **Me first** | You, then the remaining tanks, healers and DPS |

Role sorting uses WoW's assigned roles. Unassigned players follow DPS, and teammates with the same role keep their group order. Role changes during combat wait until the fight ends. Changing the order keeps an existing selection on the same unit.

**Frame shape** defaults to **Rows**. Set **Row width** from 220 to 380 and **Row height** from 36 to 64. The defaults are 252 × 40. **Square** stacks five compact health frames in the same order. **Square size** starts at 84 and ranges from 72 to 100. Switching shapes preserves both sets of dimensions.

**Row gap** adds 0–24 pixels between frames. **Layout → Party scale** scales the whole list. **Reset layout** restores rows, dimensions, gap, positions and scale while keeping your party order.

For a healer setup, try these settings together in **Party**.

| Setting | Choose | What you see |
|---|---|---|
| Status effects | All | Both filtered groups beside each teammate, with debuffs first |
| Buffs | My HoTs | Your Renew, Rejuvenation, Regrowth, Wild Growth, Lifebloom and Riptide |
| Debuffs | I can dispel | Harmful effects WoW flags as removable by your character |
| Soft target outline | Gold | A bright outline with a dark inner edge on compact frames. An extra stripe marks a matching hard target. |

**My HoTs** uses a list of supported spell ranks. Choose **My buffs** (default) to include your other effects or **Everyone** to include other players’ buffs. **I can dispel** relies on WoW’s filter and may miss dispels granted by talents. **All debuffs** (default) shows harmful effects regardless of your dispel abilities. Each group displays up to five icons.

## First party test

Target an enemy. Release both triggers and tap the D-pad up or down. The first tap selects the first visible row. The outline identifies the recipient of your next helpful spell. Move it onto a teammate. Try a direct heal, a damaging spell and another direct heal. Both heals should reach the same teammate and the attack should hit your enemy. Change allies or release both triggers and press B to clear. Direct helpful spells and items use the selection. Macros keep their own targeting rules.

Try stepping out of healing range. When WoW reports that your ally is too far away, an otherwise usable direct heal turns red. Moving back into range clears the red tint. The sample party cannot provide live range feedback.

During combat a party refresh can clear a teammate’s selection, even if the group size stayed the same. Check the outline and use ↑ or ↓ to select the intended ally again. When a selection expires, AstraPad cancels the next direct heal or helpful item unless you reselect first. It reports the cancellation in chat. The full raid uses WoW's raid frames.

## Confirming a party target

In a real party, highlight a teammate with ↑ or ↓ and press **LB + →**. Your actual WoW target changes to that teammate and the soft outline clears. Press **LB + ←** to return to the previous target. To target someone directly, hold **LB** and step through the displayed rows with **↑ or ↓**. With an enemy targeted, ↓ starts from the top and ↑ from the bottom.

For one-button confirmation, open `/apad frames` and enable **Party → A to confirm target**. This option starts off. A only confirms with a real soft selection and the triggers released. B cancels the selection. After confirming or cancelling, A resumes its usual action. You can still use LB + A for yourself with the default WoW controls.

The solo preview only tests the outline. In combat, if you switch to another friendly target by mouse or other controls, LB cycling can continue from the last ally targeted with AstraPad. Outside combat it follows your current target.

## Hotbar controls

**Queued attacks** show a gold glow and a short gold line at the top of the icon. Watch for it on Heroic Strike, Cleave, Maul and Raptor Strike. The mark clears when the attack fires or you cancel it. If you switch from Heroic Strike to Cleave, the mark moves to Cleave.

Each side has eight slots on the four face buttons and the four D-pad directions. Use **Hold** controls. The table uses Xbox labels. On PlayStation, LT and RT are L2 and R2, LB and RB are L1 and R1, and A, B, X and Y correspond to Cross, Circle, Square and Triangle.

| Input | Effect |
| --- | --- |
| LT or RT | Use the left or right side of the current set. |
| Double-tap LT or RT, holding the second press | Use the matching side of set 2. |
| Hold LT, then add RT | Extra bar 1 |
| Hold RT, then add LT | Extra bar 2 |
| Tap RB | Target the next enemy. |
| Hold RB and press Y, B, A or X | Select set 1, 2, 3 or 4 respectively. |
| Hold RB and press ↑, →, ↓ or ← | Select set 5, 6, 7 or 8 respectively. |
| Hold LB + RB in either order, then press B or Circle | Open bags. Release the shoulders to navigate. |
| Hold LB + RB and press X or Square | Toggle the small map with the quest log. This replaces the shoulder shortcut for sheathing. |
| Hold LB + RB and press ↑ | Select the visible quest tracker through WoW's gamepad shortcut. |
| Hold LB + RB and tilt the right stick up or down | Zoom in or out. Release the shoulders for normal camera movement. |
| Up or down with triggers and shoulders released | Select a party row. Both directions do nothing solo or in a raid. Menus keep their navigation. |
| B with a selection and triggers released | Clear the soft selection. |
| A with a real selection and triggers released | Confirm when enabled. Otherwise A keeps its usual action, such as Jump. |
| LB + ↑ or ↓ in a party | Target the previous or next party row directly. |
| LB + → in a party | Turn the current soft selection into your WoW target. |
| LB + ← in a party | Return to your previous WoW target. |
| LB + A | Target yourself with WoW's default settings. |
| Left or right with triggers and shoulders released | Previous or next enemy |
| Trigger + LB or RB | Previous or next enemy |
| Trigger + Back (View) | Toggle edit mode out of combat. |
| Trigger + right stick click | Extra action button when available. |

**Spell wheel.** Assign the whole Summon Demon group from the spellbook to a crossbar slot. Press the trigger and slot button to open the wheel over that slot. Point the right stick at a demon, then let it return to center to cast. If the wheel stays open, press **Cross / A** to confirm the highlighted spell. You can also use **D-pad left or right** to cycle through learned spells. **Circle / B** cancels. An individual summon still casts directly. WoW handles the native class wheels.

**In combat**, reopen a spell group normally and point the right stick at the spell (or cycle with D-pad left/right), then press **Cross / A** to cast; **Circle / B** cancels. Combat uses a pre-prepared secure wheel near the center of the screen and explicit confirmation rather than stick release, without changing your controller settings while fighting. The game still decides whether that spell can be cast in combat. Entering or leaving combat closes the previous wheel without casting. Groups that change during combat refresh when combat ends. Native class and pet wheels keep their own controls. If combat starts while AstraPad has temporary stick buttons enabled outside combat, restoring the original setting must wait until combat ends.

**Class wheels.** Choose **Hotbar → Class wheels → AstraPad icons** to show the shortcuts available to your character. Their frames match your crossbar, including the action bar style in a mixed EllesmereUI profile or AstraPad’s Starlight style.

| Class | L1 + L2 (LB + LT) | R1 + R2 (RB + RT) |
| --- | --- | --- |
| Warlock | Demonic claw · pet commands | Fel flame · pet abilities |
| Hunter | Beast paw · pet commands | Arrow · pet abilities |
| Druid | Leaf-framed paw · forms | — |
| Paladin | Radiant star · auras | — |
| Warrior | — | Crossed swords · stances |

WoW handles the wheel, right-stick selection, pet commands and autocast. A single known pet ability can activate directly.

Let the right stick center before aiming. If a native wheel ignores it, close the wheel and run `/apad wheel` to see the last stick movement and whether WoW showed a highlight.

The wheel opens above the visible bars on its side. Hiding the double-tap row gives it space closer to the main bar. Layout changes wait until combat ends. To restore the original positions and hide these icons, select **WoW default**.

**Shoulder shortcuts.** Release LT and RT first. LB and RB are L1 and R1 on PlayStation. While both are held, the shortcut panel replaces the set picker. X uses WoW's quest log binding. The other face buttons and D-pad use WoW's shortcut buttons when available, including chat on ↓ and the game's own page changes on ← and →. The ↑ tracker button needs a visible, gamepad-compatible tracker. If the client provides no named shortcut buttons, B and ↑ use the standard bag and quest log commands.

**Check `/apad status` before editing.** Sets 1–3 and both extra bars normally use native gamepad slots. Sets 4–8 use keyboard slots. Without native slots, every set uses keyboard slots. Moving an ability also changes its underlying WoW slot. Try existing spells first. Switching sets alone does not move abilities. Starting on set 1 gives 48 distinct slots across the six trigger combinations. When the main set is 2, the double taps show that same set.

You can also drag a spell to its slot with the mouse outside combat.

## Short commands

Both `/apad` and `/astrapad` work. Settings are per character.

| Command | Effect |
| --- | --- |
| `/apad status` | Check version, bonus page, manual and active sets, storage and selected unit. |
| `/apad forms` | Configure per-character form, stance and stealth sets. |
| `/apad wheel` | Check the last native wheel and stick input. List assigned spell groups outside combat. |
| `/apad errors` | Report the first and most recent blocked AstraPad action and the count. The last report survives a reload and is labeled by session and version. |
| `/apad minimap` | Hide or restore the minimap button. |
| `/apad guide` | Toggle AstraPad's upper-left guide. |
| `/apad guide on`, `/apad guide wow`, `/apad guide off` | Show AstraPad, restore WoW's preference or hide both. |
| `/apad top` | Toggle the always-visible double-tap row. |
| `/apad tap 3` | Set double-tap timing from 2 to 5 checks. Higher values allow more time. |
| `/apad edit` or `/apad lock` | Toggle the editor or protect the bar against changes. |
| `/apad bar 110 0 90` | Set the hotbar scale in percent and x/y offsets from bottom center. |
| `/apad party 110 24 -300` | Set party scale in percent and x/y offsets from top left. |
| `/apad resetlayout` | Restore both positions and sizes without touching actions. |
| `/apad log on`, `/apad log`, `/apad log off` | Enable, inspect or stop the session-only event log. |

To roll back, disable AstraPad and restore your previous addon choices. Reload the UI. Any actions you intentionally moved between WoW slots will stay there.
