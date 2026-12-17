# CON-ONMIX, Godot 4 port (prototype slice)

A Godot 4.4 version of the game. Same economy engines as the web build, ported to GDScript, plus a playable street with
menus, the Palace, year reports and the end screen. Not yet ported: enemies and shooting, chiptune audio, touch buttons
(mouse/touch clicks on options and doors do work), the Soviet regime has had the least playtesting.

## Run
Open the `godot/` folder in Godot 4.4 (free, https://godotengine.org) and press Play, or from a terminal:

    godot --path godot

Controls: A/D or arrow keys walk, E or Enter at a door, 1-3 choose, Esc back. Mouse or touch: click options and doors.

## Check the engines
`engine/*.gd` are line-for-line ports of `../engine/sim.js` and `../engine/plan.js`. This test replays the JavaScript
engines' recorded runs (`tests/expected.json`) and compares every number:

    godot --headless --path godot --script res://tests/run_tests.gd

Current result: 1200 values compared, 0 mismatches, max relative difference 0.0.

Regenerate the expected values and menu data after changing the JS engines: `node tools/dump_godot_data.js`
(needs Playwright; the data is read from `../index.html`).

## Honesty notes
- Evidence grades (A/B/C) and the "reported vs true" mechanism are the same as the web build. Grade C items
  (misreport size, subsistence line, death-rate mapping) are modelling assumptions, not findings.
- Exporting to Windows, Linux, Web and Android needs the Godot export templates (a free download in the editor).
  That has not been done or tested here.
