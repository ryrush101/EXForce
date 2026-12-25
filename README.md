# Acting Captain

An original comedy space RPG for PC, built with Godot 4.8. This is the first episode, "Opening Night".

## Play
Download a build, unzip it and run it. There is nothing to install.

| Action | Keys |
| --- | --- |
| Walk and fly | WASD or arrows, or a gamepad |
| Talk, use, strike first | E, Space or Enter |
| Party, bag, quests, logbook | Tab, I, J, L |
| Menu, saving, settings | Esc |
| Full screen | F11 |

## Work on it
Open the `game` folder in Godot 4.8 and press F5.

- `game/content/base`: the story, maps, items, skills, enemies and planets, all as JSON. Expansions are more folders like this one. Players can also drop packs into `packs` beside their saves.
- `game/src`: `core` (rules, saves), `battle`, `world`, `space`, `ui`, and `art` (every 3D model is built in code).
- `tools`: scripts that make the tiles, maps, sprites and sound, plus `shots.gd` for screenshots.
- `tests`: `content.gd` checks every reference in the packs, `sim.gd` checks fight balance, and `playthrough.gd` plays the whole game.

Run a test from the `game` folder:

    godot --headless -s ../tools/run.gd -- ../tests/content.gd
    godot --headless --fixed-fps 30 -s ../tools/run.gd -- ../tests/playthrough.gd breacher 1

Fonts: Chakra Petch and Limelight, under the SIL Open Font License (see `game/fonts`).
