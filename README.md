<img src="artwork/AstraPad.svg" width="100" align="right" alt="AstraPad controller and star">

# AstraPad

**Heal your party with a controller while keeping the boss targeted.**

AstraPad adds a cross hotbar and party frames to WoW Forever. Highlight a teammate with the D-pad, cast a heal, hit the boss and heal the same teammate again. The selection stays in place until you change or clear it.

[Get started](#get-started) · [Hotbar layouts](#hotbar-layouts) · [Party frames](#party-frames) · [Settings](#controller-settings) · [Player guide](AstraPad/README.md) · [Changelog](CHANGELOG.md)

![WoW Forever cross hotbar with Xbox prompts and one double-tap diamond above each trigger][forever-xross]

*WoW Forever style with Xross and Face only. Double-tap LT or RT to use the four slots above that side.*

**[AstraPad 1.0.1](CHANGELOG.md) · Queued attacks now glow gold**

[Download the addon ZIP](https://github.com/Raanh/AstraPad/releases/download/v1.0.1/AstraPad-1.0.1.zip) · [Get it on CurseForge](https://www.curseforge.com/wow/addons/astrapad)

## Get started

1. Install AstraPad through CurseForge or extract the **AstraPad** folder from the [release ZIP](https://github.com/Raanh/AstraPad/releases/download/v1.0.1/AstraPad-1.0.1.zip) into `_forever_/Interface/AddOns/`. Check that the file `AddOns/AstraPad/AstraPad.toc` exists.
2. Enable WoW's **Gamepad** interface and AstraPad. Disable XIV Forever and other addons that take over the same controller inputs. EllesmereUI is optional.
3. Use `/apad` to open settings. While solo, type `/apad test` to practice selecting party rows. Repeat the command to close the preview. Real healing and hard targeting need a party.

**Before editing spells**, check `/apad status`. Sets 4–8 share keyboard action slots. If the game provides no separate gamepad slots, every set shares keyboard slots.

## Controller quick start

| Input | Action |
|---|---|
| ↑ / ↓ | Select an ally for repeated heals |
| B | Clear the selection |
| LB + → / ← | Confirm the selected ally or return to your previous target |
| LB + ↑ / ↓ | Target party members directly in visible row order |
| LT / RT | Hold for the left or right hotbar. Configure double taps and trigger order under Triggers. |
| Hold RB | Choose one of eight sets |
| Hold LB + RB | Open shortcuts for bags, the quest map, zoom and more |

These are Xbox labels. PlayStation, Nintendo and generic prompts are available under **Hotbar → Controller labels**. Type `/apad help` for the full list.

## Hotbar layouts

Open `/apad triggers` to choose the double-tap layout, how many buttons it uses and which set each combination opens. You can give LT then RT a different bar from RT then LT.

**EllesmereUI · Single line · Face only**

![EllesmereUI cross hotbar with four face-button slots in a single row over each trigger][ellesmere-line]

**Starlight · Xross · All eight**

![Starlight Xross layout with two upper diamonds per trigger for all eight inputs][starlight-xross]

**Starlight · Single line · All eight**

![Starlight single-line layout with the same eight double-tap slots above each trigger][starlight-line]

## Party frames

Choose **Group order**, **Tank first** or **Me first** under `/apad frames`. The D-pad follows the visible order. For one-button confirmation, turn on **A to confirm target**. A keeps its usual action when there is no soft selection.

For healing, try **Frame shape → Square** and leave **Status effects** on **All**. Choose **Buffs → My HoTs** and **Debuffs → I can dispel**. The icons beside each teammate show your supported heals over time and effects WoW flags as removable by your character. [Party layout and filters](AstraPad/README.md#party-layout-and-selection) lists the supported spells.

| WoW Forever | Starlight |
|:---:|:---:|
| ![WoW Forever preview with five class-colored health bars and thin resource bars][forever-party] | ![Starlight preview with five numbered rows, resource values and a Frostbolt cast][starlight-party] |

*Both previews show one player and four sample teammates. Try them solo with `/apad test`.*

## Controller settings

Open **Star Compass** with `/apad`. Switch tabs with LB and RB. Under **Layout** you can move and resize the hotbar and party frames, or switch the upper-left guide between AstraPad, WoW and Off.

![Star Compass open to Hotbar, showing the visual style, controller labels, button size and spacing][star-compass]

<details>
<summary>Compare the Party settings in WoW Forever and Starlight</summary>

**WoW Forever** uses class-colored health bars. Adjust the frame dimensions and row gap while the preview is visible.

![WoW Forever party preview next to the Party settings for row order, confirmation and frame size][forever-party-settings]

**Starlight** shows numbered rows, resource values and a cast in progress.

![Starlight party preview and Party settings with a sample Frostbolt cast][starlight-party-settings]

</details>

## Feedback

[Report an issue](https://github.com/Raanh/AstraPad/issues) with your addon version, game build, controller, button order and whether you were in combat. Check `/apad errors` and remove private chat and other players' names from any screenshots.

## Build and verification

Run these commands from the project root.

```sh
python3 package.py
python3 tools/test.py
```

Packaging uses only Python's standard library. The test runner requires Lua 5.1 or Python's `lupa.lua51`. It rebuilds the ZIP and extracts a clean copy for every suite. The suites simulate WoW's APIs and exercise the Lua snippets installed on secure frames. Client rendering, native protected execution and actual page signals still require in-game checks.

The installable archive and SHA-256 file are in `dist/`. The source archive is in `build/`. Only the installable ZIP belongs in a WoW addon manager. The two archives exclude saved variables, reference addons, previous builds and screenshots.

## Publishing to CurseForge

Every push to `main` runs the [build and tests](https://github.com/Raanh/AstraPad/actions/workflows/curseforge.yml). A manual run also checks the build without uploading. A **new version tag** on a commit in `main` triggers the same checks and submits the installable ZIP to [CurseForge](https://www.curseforge.com/wow/addons/astrapad) after they pass.

| Tag format | Example | CurseForge channel |
|---|---|---|
| `vX.Y.Z-beta` | `v0.5.3-beta` | Beta |
| `vX.Y.Z` | `v1.0.1` | Release |

1. Update the numeric version in `AstraPad.toc`, `Core.lua` and the player guide. Put the new notes under `# AstraPad X.Y.Z` at the top of `CHANGELOG.md`. Check the tested WoW Forever version in `tools/curseforge.py`.
2. Push to `main`, check the Actions run and test in game. Preview the upload metadata locally with `python3 tools/curseforge.py v0.5.2-beta` after building, substituting the intended tag.
3. Tag the tested commit and push just that tag. For example, use `git tag v0.5.2-beta <commit>` followed by `git push origin v0.5.2-beta`. Use a fresh version for each new build.
4. Open the Actions summary for the submitted file ID. CurseForge reviews files before publication. If the upload step fails, check the project files before retrying to avoid duplicate uploads.

Maintainers keep the CurseForge author token in the GitHub Actions secret `CURSEFORGE_TOKEN`. Leave CurseForge's own automatic packaging disabled. The workflow sends the tested ZIP, the current changelog section and project relations to project `1882700`.

## Artwork

The checked-in TGA files are ready to use. To redraw them on macOS, run `sh tools/render.sh` with Swift and AppKit installed. This also produces PNG previews in `build/preview/` and a 400 × 400 logo in `build/AstraPad-400.png`. The renderer reads the project's SVG and uses vector paths for every UI texture. The package checks dimensions, encoding and SHA-256 against [the artwork manifest](artwork/manifest.json). Review any intentional drawing changes before updating that file.

## In-game test plan

<details>
<summary>Show the 22 in-game checks for contributors</summary>

1. **Upgrade and isolation.** Close the client and back up the existing addon folder and per-character settings. Start with a clean installation of the test ZIP. Use a character with the WoW gamepad interface active. Test with AstraPad alone first. Check `/apad status` for 1.0.1 and verify existing trigger routes, scale and positions.
2. **Appearance.** Try AstraPad and Starlight with Single line and Xross. Check controller hints, empty and occupied actions, proc glow, cooldown sweep, stack counts and editor prompts. Test a known cooldown. Look for clipped text, blank or solid-color textures and displaced icons. Check the same screens with EllesmereUI enabled.
3. **Targeting.** Solo, ensure up and down do nothing outside menus. Use `/apad test` to check party selection, names, class and role art, then end the preview. In a real party, keep an enemy targeted through two helpful spells on the same ally, with an attack between them. Confirm B cancels. Check aura edges, casts and debuffs.
4. **Forms off.** Check that automatic switching starts on. Turn it off in `/apad forms` and record the manual set. Try a learned stance, stealth or a druid form. Use `/apad status` to identify the page. Verify the manual set stays visible. Re-enable the switch for the next test.
5. **Forms on.** Out of combat, use `/apad forms` to assign existing sets with distinguishable actions. Try Rogue Stealth and exit. On a druid, try Cat → Prowl → Cat → Bear → caster and repeat a form cast. Test a warrior stance when available. Check the displayed set and action after each transition. Repeat with LT or RT held. A form without a page should keep your manual set.
6. **Overrides.** Select another set with R1 while shifted. Check that the next page activates its assignment and leaving the form restores the new manual choice. Try a page set to Manual. Check double taps and both ordered trigger combinations and keep a soft target through a form change. Disable automatic switching while shifted outside combat. Verify that it stays off after a reload.
7. **Controls.** Verify all eight sets, L1 + R1 shortcuts, spellbook X and Y, and the slot editor. Use expendable slots for editing. Sets 4–8 share keyboard slots. Test the minimap button and both options menus, including clicking outside Blizzard Settings and entering combat. Check `/apad errors` and the client's Lua error log.

8. **Menu navigation.** Open Start, go right with R1, choose the AstraPad icon and release the stick. Check B returns to play, then try the controller menu from Options → AddOns → AstraPad and check B returns to its category. Repeat with Questie Forever Gamepad enabled. Confirm the button appears on the minimap rim or inside OneForAll's bar. Check `/apad status` and `/apad errors` if a shortcut fails.

9. **Controller labels.** Use Hotbar → Controller labels to cycle through all four manual layouts. Check the prompts in Starlight and the flat theme, edit a slot without moving it, hold both shoulders, and test the layout mover. Verify the same physical buttons still reach the same actions. Reconnect a pad with Auto selected, then with a manual override.

10. **Star Compass.** Open `/apad` and cycle the five icons with the shoulders. Check each sector highlights and the trigger lettering matches your controller. Go up from the first Hotbar setting to the last and back down. Test the scroll arrows and mouse wheel. Open Layout, move a frame and check the veil disappears. Cancel the move, then cancel a pending layout reset. Verify the compass closes on combat entry. Change **Layout → Menu size** and check 50%, 65% and 100%. Confirm the smaller menu leaves the area outside it undimmed, then reopen it and check the size was retained.

11. **Range feedback.** With an enemy targeted, select a real teammate and walk in and out of range of a direct heal. Check the red tint, then switch teammates and press B. Try a helpful item, an attack and a macro. Confirm the enemy stays targeted. Recheck the selected teammate after a party member leaves or a slot is reassigned in combat.

12. **Starlight and positioning.** Use `/apad frames` to change the health and outline colors. Target the selected teammate directly to check the combined highlight. Move the party to the right edge. Check buffs and debuffs grow inward and return to the right when you move back. Repeat with a real party and a sample party at 60%, 100% and 180%.

13. **Refresh and recovery.** Hide the double-tap row. Reveal an active proc or cooldown by double tapping, then try both trigger orders. Verify charges, resource tinting and glow after slot changes. Reconnect outside combat and check single LT and RT, the set picker and shoulder shortcuts. If the device changes in combat, check the mapping again after combat and inspect `/apad errors`.

14. **Party rows.** With Follow EUI and a real party, select yourself with the D-pad and confirm a border on all four sides. Check it with an enemy targeted, with yourself targeted, at full health and with absorbs. Repeat in Starlight. Try both size extremes, a nonzero row gap and both screen edges. Verify name clipping, power, casts, auras, mouse targeting and layout reset with undo.

    **Healer check.** Select an ally and switch to Square. Try sizes 72 and 100. Verify the same ally stays selected, including when out of range. Set Status effects to All, Buffs to My HoTs and Debuffs to I can dispel. Apply a supported HoT and a long buff. Only your HoT should appear among buffs, alongside any dispellable debuff. Check the timer, refresh, expiration and removal in combat. Compare Everyone and All debuffs outside combat. Switch back to Rows and verify the original width and height.

15. **Role order.** Use a group with assigned roles. With B to clear between tests, check the first row and D-pad traversal in Group order, Tank first and Me first. Heal a teammate, change the order out of combat and check the same teammate remains selected. Check an assignment change during combat keeps the current layout until combat ends. Try an unassigned player and the solo preview.

16. **Party hard targets.** From an enemy, select a real teammate, press LB + →, release LB and check the actual target and cleared outline. LB + ← should restore the enemy. Use LB + ↑ and ↓ through a sorted group in both directions. Check self-targeting with LB + A. Enable Party → A to confirm target and repeat in combat. Check A jumps after B or confirmation, LT + A casts, and both shoulders still open shortcuts.

17. **Gamepad guide.** Check the upper-left guide against the native legend. Try LB, RB, both shoulders, both triggers in each order, double taps, a soft selection, controller label changes, the spellbook and menus. Check Layout → Gamepad guide in AstraPad, WoW and Off modes. Reload each setting and confirm WoW retains its original preference.

18. **Button frames.** Select Follow EUI and check filled and empty slots in all four EllesmereUI looks. Check the right and bottom edges on both rows and the editor preview. Hold a trigger and check a highlighted spell for a single outline. Switch to Starlight and back to verify masks and controller hints.

19. **Spell wheel.** Place Summon Demon as a group and an individual summon in separate slots. Open the group outside combat and check that the wheel stays over its slot after releasing the trigger. Point the right stick at a learned demon and release to cast. Check the highlighted name, gaps, diagonal movement, D-pad cycling, Cross / A confirmation and Circle / B cancellation. Repeat on a double-tap bar and near the screen edge. Enter combat while the wheel is open. Verify it closes without casting, then reopen in combat. Point the right stick at a spell and press Cross / A to cast (stick release alone must not cast). Try the Hunter Aspects group and switch Cheetah → Hawk while fighting; repeat on another class, with D-pad confirmation, cancel, native wheel priority and combat exit. Verify triggers and ordinary bindings recover after every close. Run `/apad wheel` and `/apad errors` after testing.

20. **Native class wheels.** With a warlock or hunter pet active, test L1 + L2 for commands and R1 + R2 for abilities. Check both wheels clear the visible double-tap rows. Try Single line, Xross, hidden upper rows and a moved bar. Verify the icons disappear when their shortcuts are unavailable. Check right-stick selection, autocast and cancellation both in and out of combat. Choose **Hotbar → Class wheels → WoW default** to verify restoration, then switch back to AstraPad icons.

21. **Class icons.** Compare all seven shortcuts with the [class table](AstraPad/README.md). Switch between Starlight and Follow EUI. Check each icon keeps its shape and matches the crossbar frame in all four EllesmereUI looks, including a mixed profile. Check small and large buttons for clipped corners or a second border.

22. **Queued attacks.** Queue Heroic Strike, Cleave, Maul or Raptor Strike and release the trigger. Check that the gold glow and short line stay on the icon until the swing fires. Queue again and cancel before the swing. Both marks should clear. On a warrior, replace Heroic Strike with Cleave and check that the marks move to Cleave.

To roll back, close the game and restore the backed-up folder and settings. Changes made to WoW action slots persist independently.

</details>

## License

[MIT](LICENSE). AstraPad adapts the controller, hotbar, editor and party code of [XIV Forever](https://github.com/waldnercharles/XIVForever) by waldnercharles. It ships its own artwork. See [NOTICE.md](AstraPad/NOTICE.md).

[forever-xross]: https://raw.githubusercontent.com/Raanh/AstraPad/9a5f2fb95dd654e4aded9e51a2980f8eff0ce6d6/docs/screenshots/01-wow-forever-xross.png
[star-compass]: https://raw.githubusercontent.com/Raanh/AstraPad/9a5f2fb95dd654e4aded9e51a2980f8eff0ce6d6/docs/screenshots/02-star-compass.png
[ellesmere-line]: https://raw.githubusercontent.com/Raanh/AstraPad/9a5f2fb95dd654e4aded9e51a2980f8eff0ce6d6/docs/screenshots/03-ellesmere-compact.png
[starlight-xross]: https://raw.githubusercontent.com/Raanh/AstraPad/9a5f2fb95dd654e4aded9e51a2980f8eff0ce6d6/docs/screenshots/04-starlight-xross.png
[starlight-line]: https://raw.githubusercontent.com/Raanh/AstraPad/9a5f2fb95dd654e4aded9e51a2980f8eff0ce6d6/docs/screenshots/05-starlight-single-line.png
[forever-party-settings]: https://raw.githubusercontent.com/Raanh/AstraPad/9a5f2fb95dd654e4aded9e51a2980f8eff0ce6d6/docs/screenshots/06-wow-forever-party-settings.png
[starlight-party-settings]: https://raw.githubusercontent.com/Raanh/AstraPad/9a5f2fb95dd654e4aded9e51a2980f8eff0ce6d6/docs/screenshots/07-starlight-party-settings.png
[forever-party]: https://raw.githubusercontent.com/Raanh/AstraPad/9a5f2fb95dd654e4aded9e51a2980f8eff0ce6d6/docs/screenshots/08-wow-forever-party.png
[starlight-party]: https://raw.githubusercontent.com/Raanh/AstraPad/9a5f2fb95dd654e4aded9e51a2980f8eff0ce6d6/docs/screenshots/09-starlight-party.png
