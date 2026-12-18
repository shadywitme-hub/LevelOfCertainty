LevelOfCertainty 0.2.27-alpha by Amidamaru
Azeroth Survivors Reborn • GPL-3.0 • See LICENSE in the ZIP.
Spell tracker: hover main spells and active/passive racial icons for tooltips. Native spell details are used when supported; otherwise available ability information is shown. Upgrade + tooltips remain separate.
Back up your existing addon folder outside AddOns. Install this ZIP's LevelOfCertainty folder inside AddOns. Keep SavedVariables. No separate SDK, Observer, or Survivor UI installation needed. Uses the game's bundled APIs.

Combat text and minimap
Use the circular 123 button on the minimap or /loctext to open four live sliders. Preview values appear when idle. Size runs from 50% to 150% with 75% as default. Distance runs from -100 to +100 with 0 centered. Height moves both areas vertically from -300 to +300, starting at zero. Speed ranges from 50% to 200% and starts at 100%. Select Upwards (default) or Downwards. Reset text restores all four sliders and the direction. The idle samples animate without affecting either meter.
Drag 123 with the left mouse button around either minimap shape, even when the map is locked. Its position is saved separately. /locmap reset also returns 123 to its starting position. The circular chest button still controls chest marker size.
The map starts square and locked. Click its padlock to reveal Move and the lower-right resize grip. Use the shape button in the 123 menu or /locmap round and /locmap square. /locmap reset restores size and position. /locmap unlock and /locmap lock also work. Square mode adjusts the rim distance returned by the bundled minimap projection helper. Round mode restores it.
Use + on Character stats and Encounter timers to adjust their backgrounds independently. Timer tracks follow the slider. Fills and text stay bright.
Only outgoing damage from the hero and owned sources is included. Same-source hits within 120 ms are grouped. A group with a reported crit is gold. Summary events supply damage and counts but no crit flag. A fallback icon is used for unknown spells. The damage meter is independent.
/loctext off restores native outgoing numbers and disables the feed. /loctext on enables it. /loctext reset restores slider defaults. /loctext status reports the feed and native switches changed. The addon temporarily disables supported outgoing damage number settings during runs and restores them on exit. If the client draws additional numbers independently they may still appear.
Try a short Proving Grounds fight. Check for duplicate floating numbers, the clock and map corners, gear changes and a level-up. Adjust each background and verify the saved layout after reopening the game.

Other checks
1. Enter a solo run. Click the bottom-left bar chart on Current to toggle Overall. Gold means visible. Before a reset, both should match.
2. Deal damage with several spells. Press Reset. Current should clear and time should restart. Overall should keep its totals. The server sends about one update per second. A hit near the boundary can be assigned to the next period.
3. Hide Overall. Fight, reset again, and show Overall. Its elapsed time and damage should still cover the whole run. Check /locdps status. A fresh run should begin with fresh totals.
4. Lock, move and resize the panels and frames. Exit normally and check positions next run.
5. Check the first level-up with existing spell upgrades. Look for one +, hover for reasons, reroll and select. Check for duplicate native HUD elements and overlap with card buttons.
6. Verify normal yellow, cursed purple and boss blue overhead chest icons. Confirm arrow turning is unchanged.

Meter
/locdps current and /locdps overall independently toggle panels. Current starts visible. Overall starts hidden. Both data sets stay active while hidden.
/locdps reset resets Current only. The native checkpoint lives in the UI session, so reloading can return Current to the run totals. Overall is the server's self damage for this run, including bosses. The last 20 completed periods are retained in memory only. No bulk dump.
/locdps layout restores meter positions and scales. /locdps status prints both durations and totals.
Eight rows per panel, sorted by damage. Use the mouse wheel to scroll. Both meters show damage done, DPS in parentheses and percentage share in separate columns. Personal damage only.
Click + to show or hide the background slider. Drag or scroll it from 10% to 100%. Settings are independent. If the panel is against the left edge, the slider opens on its right.
Top-right lock controls movement and resizing. Drag the lower-right corner when unlocked. Only Current has a top-center Reset. Overall has an empty top center.

Other displays
/locframes toggles player, hostile target, party and boss frames. Boss uses a generic portrait when no unit token is available. Your purple bar shows run XP. Party and hostile frames show health only. Only run rings, trinkets and amulets appear above your frame. Aura and gear coverage depend on available client fields. Auras are limited to fit the row.
/locaction toggles the automatic spell tracker. Spell icons remain fully visible during cooldowns; no cooldown countdown or sweep is shown. Cooldown data is still used for upgrade recommendations. The upper small icon is the active racial and the lower one is the passive racial. Missing picks leave the corresponding slot blank. Gold and chest price use run values. No additional currency is guessed.
Padlock controls both movement and scaling. Drag the unlocked frame or use its corner grip. Keep the bundled UI enabled. Matching native displays are put away automatically while their replacements are visible.
/lochud native restores the original HUD alongside the addon. /lochud auto resumes automatic hiding. /lochud status reports the active changes. Reborn layout edit mode temporarily restores the original displays.
Check player and target bars, spells, resources and Damage Done in Proving Grounds. Toggle both addon meters off to check restoration, then turn Current back on.
/locvisual lock | unlock | arrows | plates and /loc status retain previous behavior.

Upgrade suggestion is advisory. It never clicks cards. Only matching known active spells are eligible. No plus for a new-spell-only hand or jewelry. Equal scores use offer order. The score blends current and run damage shares and DPS, ramping current weight to 60% over 15 run seconds. It gives missing history a neutral share. Card damage, cooldown, area, duration, critical and target bonuses are estimates. Boss presence reduces the area/target weights. A matching spell name in gear or matching key adds 8%. The rank shown comes from the card. Only explicit card effects are scored. Crit/CDR caps are considered when available. No complete set conversion model, hidden rank breakpoints, immunity detection or special handling of healing/absorb cards. Check actual picks before relying on suggestions.

Chest arrows
Gold points to regular chests, blue to boss chests and purple to cursed chests. Right-click an arrow to lock or unlock it. The original LevelOfCertainty artwork uses 108 directions.

Use <> on Character stats to switch between stacked and side-by-side layouts. Unlock the target frame to position the boss preview.

0.2.25: retain suppression of rendering regions of both native StatusBars; preserve values and restore region opacity on /locvisual plates opt-out. Remove temporary diagnostics and opacity hook.

0.2.26: restore Azerite-aware nameplate opacity and original backdrop alpha; disable fallback enemy markers on opt-out. Chest markers unchanged.
