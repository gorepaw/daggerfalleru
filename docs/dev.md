# Developer Workflow

## Golden rule
**Close RPG Maker VX Ace before any outside tool edits `Data/*.rvdata2`.**
The editor keeps the whole database in memory and overwrites the files on save.

## Where code lives
- `src/` — all custom and vendor Ruby, as plain UTF-8 `.rb` files.
- `src/_order.txt` — load order (paths relative to `src/`).
- Script Editor → Materials → **SrcLoader** — a small loader that evals the files
  listed in `_order.txt`. Its source is `tools/loader.rb`.
- Stock RGSS3 scripts stay untouched in the Script Editor.

To add a script: drop the `.rb` in `src/` (vendor code under `src/vendor/<author>/`),
add its path to `_order.txt`, and log it in `docs/credits.md` if it's third-party.
You do **not** need to open the editor for this.

## tools/rvscripts.py
Reads/writes `Data/Scripts.rvdata2` without the editor (editor must be closed).

```
python -X utf8 tools/rvscripts.py list
python -X utf8 tools/rvscripts.py extract <dir>        # dump all scripts as .rb
python -X utf8 tools/rvscripts.py show Main
python -X utf8 tools/rvscripts.py set SrcLoader tools/loader.rb
python -X utf8 tools/rvscripts.py roundtrip            # sanity check
```

## tools/bake_climate.py
Rebuilds `Data/WorldClimate.rvdata2` (the overworld's climate grid, used for travel time per step)
from `CLIMATE.PAK` in your Daggerfall install. Rerun it if the world map size changes.

```
python -X utf8 tools/bake_climate.py "C:/Program Files (x86)/Steam/steamapps/common/The Elder Scrolls Daggerfall/DF/DAGGER/ARENA2" --size 320x160
```

## tools/datatool.sh (edit the database without the editor)
Runs a Ruby script inside the game (`src/dev/data_tool.rb`), so it can `load_data` / `save_data`
`Data/*.rvdata2` with the real `RPG::` classes. Editor must be closed. Scripts live in `tools/data/`:
`dump_classes.rb`, `dump_system.rb`, `check_classes.rb` (read-only), `make_classes.rb` (writes classes 2–19,
backs up to `backups/`).

```
bash tools/datatool.sh tools/data/make_classes.rb
```

## tools/bake_monsters.py
Regenerates `src/data/df_monsters.rb` from `MONSTER.BSA` plus Daggerfall Unity's `EnemyBasics.cs`
(download it once). `tools/data/make_monsters.rb` then writes enemies 25–65 and troops 11–25.

```
python -X utf8 tools/bake_monsters.py "<...>/ARENA2" path/to/EnemyBasics.cs
bash tools/datatool.sh tools/data/make_monsters.rb
```

## tools/bake_careers.py
Regenerates `src/data/df_careers.rb` (the 18 Daggerfall careers: skills, HP per level,
advancement multiplier, attributes) from `CLASS*.CFG` in your Daggerfall install.

```
python -X utf8 tools/bake_careers.py "C:/Program Files (x86)/Steam/steamapps/common/The Elder Scrolls Daggerfall/DF/DAGGER/ARENA2"
```

## tools/bake_factions.py
Regenerates `src/data/df_factions.rb` (365 factions: name, type, parent, starting rep, region, power,
guild/social group, allies, enemies, children) from `FACTION.TXT`.

```
python -X utf8 tools/bake_factions.py "C:/Program Files (x86)/Steam/steamapps/common/The Elder Scrolls Daggerfall/DF/DAGGER/ARENA2"
```

## Logs (`logs/`, not committed)
- `logs/boot.log` — written every launch: loaded src files and detected Yanfly scripts.
- `logs/error.log` — written on any crash (load-time or runtime) with a backtrace.
  Paste this when reporting a bug.

## Automated battle smoke test
`src/dev/autotest.rb` does nothing unless `logs/autotest.flag` exists. With the flag,
`Game.exe test` skips the title, fights troop 1 on auto-battle, writes
`logs/autotest.log` and quits.

```
touch logs/autotest.flag && ./Game.exe test; cat logs/autotest.log; rm logs/autotest.flag
```
Or run `tools/autotest.sh [troop ids]` (default `1 11 14`: troop 1 must be won, the others must finish).
Test runs are silent. The log also has `sample:` lines with hit chance and damage numbers. It also runs the calendar self-test (`src/dev/calendar_test.rb`)
and the skill test (`src/dev/skills_test.rb`), and fails on any `CALENDAR FAIL` / `SKILLS FAIL` line. Keep the game window focused while it runs: RGSS pauses
when the window loses focus, which shows up as a timeout.

## Test room (Phase 2 exit test)
Map 8 "DEV: Test Room" is a small Fighters Guild hall. It has a class registrar (class pick), a guildmaster, a contract clerk with a
3-day rat contract, a rat nest (battle), a training post (random tier 1 fight, or drill Long Blade for 2
hours), a bed (rest until dawn / 1 day / 28 days), a notice with your level, rep, rank and guild skills,
and a clock. To get there, start a new game: the crystal next to the start spot in Gothway Inn warps you in.

The map is generated: edit `tools/data/make_test_room.rb` and rerun it (editor closed) instead of editing
the map by hand. It rebuilds map 8 and the crystal in place.

```
bash tools/datatool.sh tools/data/make_test_room.rb
bash tools/roomtest.sh
```
`tools/roomtest.sh` plays the room by itself (`src/dev/room_test.rb`). It picks Warrior, joins the guild, takes and finishes
the contract, fights, drills, waits 28 days, gets promoted, opens the journal and opens the character sheet and walks out. It ends with
`ROOM PASS`. Screenshots go to `logs/room_*.png` (`DF::Shot.save(path)` in `src/dev/screenshot.rb`
works anywhere).

## Release (Phase 8)
Encrypted builds don't include `src/`. Before encrypting, the `src/` files must be
baked into the Script Editor (a `bake` command for rvscripts.py is planned), and the
`dev/` scripts removed from the load order. Also delete map 8 "DEV: Test Room" and the
"DEV: Test Room crystal" event in Gothway Inn.
