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

## tools/data/make_items.rb
Builds the weapon / armour / consumable roster across the full material ladder (iron→daedric): 12 weapon types ×
10 materials, helm/cuirass/shields per material, and a healing/magicka potion ladder. Rerunnable; finds entries by
name so reruns reuse slots. Iron/Steel are the templates, silver→daedric are derived. Combat reads dice + material
from item names, so no note tags are needed (except battleaxes, which get `<df_damage: 2-16>`). Standalone — not
part of the location-generator chain below. Guarded by `src/dev/items_test.rb`.

```
bash tools/datatool.sh tools/data/make_items.rb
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
and a clock. To get there, walk into Gothway Inn (or start a new game and leave Privateer's Hold): the crystal
next to the inn's entrance warps you in.

The map is generated: edit `tools/data/make_test_room.rb` and rerun it (editor closed) instead of editing
the map by hand. It rebuilds map 8 and the crystal in place.

```
bash tools/datatool.sh tools/data/make_test_room.rb
bash tools/roomtest.sh
```
`tools/roomtest.sh` plays the room by itself (`src/dev/room_test.rb`). It picks Warrior, joins the guild, takes and finishes
the contract, fights, drills, waits 28 days, gets promoted, opens the journal and the character sheet, and walks out. It ends with
`ROOM PASS`. Screenshots go to `logs/room_*.png` (`DF::Shot.save(path)` in `src/dev/screenshot.rb`
works anywhere).

## Generator run order
Each `tools/data/make_*.rb` rebuilds its maps from scratch, so the scripts that patch other maps must run after it:
1. Location generators (`make_privateers_hold.rb`, `make_gothway.rb`, `make_barrowmere.rb`, the cities and dungeons).
   `make_test_room.rb` after `make_gothway.rb` (it adds the inn's crystal).
2. `make_overworld.rb`: overworld entrances (at the canonical coords from `docs/main_quest_locations.md` /
   `docs/worldmap_capitals.md`) and every location's exit.
3. `paint_overworld_land.rb`: fills the two regions whose land was never drawn (left as black/blocked void) —
   the NW Daggerfall landmass and the East Wayrest/Menevia coast — so their hubs sit on reachable land. Leaves
   the Iliac Bay as sea. Terrain-only; order vs. `make_overworld.rb` doesn't matter (different data), but it
   must precede carve/docks.
4. `carve_overworld_roads.rb`: stamps a walkable plaza around each overworld entrance and, where one is sealed
   inside mountains, a short road to its landmass. **Sea-aware** — it never paves water, so the landmasses stay
   separated by the bay (crossed by boat, not on foot). Mantellan Crux is left unreachable (teleport-only).
   Idempotent; re-verifies and logs `CARVE PASS`.
5. `make_boat.rb`: the drivable boat for the Iliac Bay. The ship is left unplaced until the main quest sends you
   on from the Daggerfall court (stage `:aubki_nulfaga`); a parallel overworld event then berths it at the
   Daggerfall quay (ship tile `[65,73]`, quay `[65,72]`) with a one-time notice. You board and steer it across
   the open sea yourself (no fast travel) to the Isle of Balfiera and Sentinel's landmass. Needs the entrances
   and the land, so it runs last. Guarded end-to-end by `tools/worldtest.sh`.
6. `make_quest_spots.rb`: the "QS:" events for generated guild contracts (`src/content/quest_spots.rb`).
7. `make_companions.rb`: the companion actors and the "CO:" inn/city recruit events (`src/content/companions.rb`).

Rerunning one location generator means rerunning steps 2–7 afterwards.
If a test was interrupted, delete a leftover `logs/autotest.flag` first, or the game runs that test instead of the script.

## Privateer's Hold (starting dungeon)
Map 3 "Privateer's Hold" is where a new game starts. The intro runs (storm, name, class pick), then the player climbs
from a wreck cove through the caves and the old privateer hold, gets the captain's key past an imp, opens the gate and
leaves for Gothway Garden (west gate). Five visible enemies (2 rats, 2 giant bats, the imp), five chests, a bed.
Losing a fight sends you back to the cove with full HP; you can run from any fight.

The map is generated from the ASCII plan at the top of `tools/data/make_privateers_hold.rb`. Edit the plan (rooms,
decor, event letters) or the event code there and rerun it (editor closed); don't edit the map in the editor. It
rebuilds the map, sets the new-game start, and checks that every event and floor tile can be reached on foot and
that the player can't walk onto walls or water. It also owns the Captain's Key item and the `PH:` troops (found by name).
Shared generator helpers (autotile shapes, event commands, reachability) are in `tools/data/map_lib.rb`.

```
bash tools/datatool.sh tools/data/make_privateers_hold.rb
bash tools/holdtest.sh
```
`tools/holdtest.sh` plays it by itself (`src/dev/hold_test.rb`): Warrior, every chest and note, all five fights
(retried after a loss), key, gate, exit. It ends with `HOLD PASS`. Screenshots go to `logs/hold_*.png`.

## Gothway Garden (first town)
Map 5 "Gothway Garden" is the hedged town the hold's exit leads to (west gate). It has a cobbled square and well,
seven people outside (two gate guards, farmer, child, beggar, fruit seller, townswoman), two locked houses, and five
interiors under it in the map tree: map 6 Gothway Inn (room for 10 gold, rumors), 9 General Store and 10 Smithy (shops,
open 6:00–18:00, the door is locked otherwise), 11 Temple of Arkay (healing, donation, joining) and 12 Fighters Guild
(guildmaster, contract board, training post; open 11:00–23:00). The west road leads out to the overworld; the east road
goes to the Ostler orchard (map 14), whose far end also leads out to the overworld (`make_overworld.rb` rewires both).

All eight maps (the six above, the store cellar and the orchard) are generated by `tools/data/make_gothway.rb` (town layout in code, interiors from ASCII plans) with the same
reachability and leak checks as the hold. It wipes the inn's events, so rerun `make_test_room.rb` after it to put the
test room crystal back (the hold's smugglers also read the temple map, so after changing the temple rerun
`make_privateers_hold.rb` too):

```
bash tools/datatool.sh tools/data/make_gothway.rb
bash tools/datatool.sh tools/data/make_test_room.rb
bash tools/towntest.sh
```
`tools/towntest.sh` (`src/dev/town_test.rb`) starts at the west gate with 300 gold, talks to everyone, uses both shops,
the temple's three services, joins the guild, drills, rents a room, finds the store locked at night, tries a locked house
and both roads. It ends with `TOWN PASS`. Screenshots go to `logs/town_*.png`.

## Fighters Guild contracts (Gothway)
The guild hall's contract board offers three handmade contracts, one at a time (`src/content/gothway_contracts.rb`, engine
`src/systems/contracts.rb`): rats in the store cellar (map 13, stairs at the back of the store), an orc in the Ostler orchard
(map 14, through the east gate), and, at Journeyman rank, smugglers in Privateer's Hold. Each target is an event that only
shows while its contract's switch is ON (401–403). The guildmaster pays out when you report back. Losing a contract fight
wakes you in the temple.

Text, rewards and deadlines live in the content file. The cellar, orchard and their enemies are built by `make_gothway.rb`,
the smugglers by `make_privateers_hold.rb`.

```
bash tools/guildtest.sh
```
`tools/guildtest.sh` (`src/dev/guild_test.rb`) starts in the guild hall as a Warrior with steel and leather, joins, plays all
three contracts (with a promotion between the second and third) and ends with `GUILD PASS`. Screenshots: `logs/guild_*.png`.

The hold, town and guild walkthroughs run on `src/dev/route_test.rb` (a list of steps: stand next to an event and start it,
screenshot, or call a proc). All of these walkthroughs share their keyboard/battle hooks in `src/dev/walk_test.rb`.

## Overworld travel (main-quest reachability)
```
bash tools/datatool.sh tools/data/make_overworld.rb
bash tools/datatool.sh tools/data/paint_overworld_land.rb
bash tools/datatool.sh tools/data/carve_overworld_roads.rb
bash tools/datatool.sh tools/data/make_boat.rb
bash tools/worldtest.sh
```
`tools/worldtest.sh` (`src/dev/world_test.rb`, flag `world`) starts on the overworld where the hold lets out and
**actually travels** it (its own BFS over `Game_Map#passable?`, not the teleport that `route_test.rb` uses): it
WALKS across each landmass and SAILS the Iliac Bay by piloting the ship (walk to the quay, `get_on_vehicle`,
steer over the water with a BFS over `ship_passable?`, `get_off_vehicle` on the far coast). Route, in main-quest
order: walk Hold → Gothway → Daggerfall on the continent, advance the quest to `:aubki_nulfaga` so the harbour
event berths the ship, sail to the Isle of Balfiera for Direnni Tower, sail to Sentinel's landmass for Sentinel
City and Underking's Crypt, sail back and walk to Wayrest — entering each location and confirming the transfer.
The pathfinder avoids solid event tiles. Random encounters are suppressed (combat is the job of
`tools/autotest.sh`); this test only proves the beats are reachable. Ends with `WORLD PASS` / `WORLD FAIL`.
Depends on `paint_overworld_land.rb`, `carve_overworld_roads.rb` and `make_boat.rb`.

## Mages Guild (Daggerfall)
Daggerfall City has a second guild: map 43 "Daggerfall Mages Guild" (faction 40), a building generated by
`tools/data/make_daggerfall.rb` along with the rest of the city. Joining needs magic skills (the faction
system's skill gate), so a melee-only character can't. It has no handmade contracts — the board posts the
quest generator's mage-flavoured contracts immediately (`content/quest_spots.rb` registers guild 40 with its
own slay/fetch/deliver templates that reuse the shared dungeon quest spots).

Because `make_daggerfall.rb` rebuilds Daggerfall's maps, rerun the downstream generators after it, in order:
`make_overworld.rb`, `make_quest_spots.rb`, `make_companions.rb` (they re-add the overworld entrance, the inn's
guild-contact quest spot, and the inn/city companion events).

## Guild halls & temples in the capitals
Each regional capital has a guild district added by extending its city generator. The cities were widened
eastward to make room (Daggerfall 60→72, Sentinel 40→52, Wayrest 50→64); the south gate, arrival point and
overworld entrances are unchanged. The halls:

- **Sentinel** (`make_sentinel.rb`, maps 44–46): Thieves Guild (42), Temple of Zenithar (deity 22), Knights of
  the Flame (410).
- **Wayrest** (`make_wayrest.rb`, maps 47–49): Dark Brotherhood (108), Temple of Mara (deity 24), Knights of
  the Rose (409).
- **Daggerfall** (`make_daggerfall.rb`, maps 50–51, plus the Mages Guild above): Temple of Kynareth (deity 35),
  Knights of the Dragon (368).

Guild-type halls (thieves/brotherhood/knightly) have a guildmaster (`df_contract_report(id) || df_guildmaster(id)`),
a `df_contract_board(id)` board, a member and a training device, and are registered in `content/quest_spots.rb`
with faction-flavoured templates reusing the shared dungeon quest spots. Temples mirror the Temple of Arkay
(healing, 50-gold donation, join via `df_guildmaster(deity)`) and have no board. After changing any of these three
city generators, rerun the downstream chain (`make_overworld.rb`, `make_quest_spots.rb`, `make_companions.rb`) as above.

## Crime & the law
Skill-checked crime lives in `src/systems/crime.rb` (`DF::Crime` + interpreter helpers). Legal reputation is the
"People of <region>" faction rep (518 Daggerfall/Gothway, 523 Sentinel, 526 Wayrest); the bounty is a per-region
hash on the party. Events pass the region id in:

```
df_pickpocket(523)                              # on an NPC "mark"
df_breakin(518, :difficulty => 40)              # on a locked door with no interior
df_watch(526, :line => "Keep the peace.")       # on a guard
```

Getting caught runs `df_arrest(region)`: pay / surrender (jail time) / resist / run. The Resist branch reserves
the common event "CRIME: Guard Battle" (a real battle must be an event command). Its enemy/troop/common event are
built by `tools/data/make_crime.rb` (rerun it once; it's independent of the city generators). To make a locked
building lootable, give its BUILDINGS door-opts a `:region` (and optional `:difficulty`); the shared `door_event`
turns a `:region` door into a `df_breakin`. Covered by `src/dev/crime_test.rb`.

Note: all three capital generators now assign `city.events` before saving — if you write a new city generator,
don't forget it, or the exterior map saves with no events (the bug that had left Sentinel City empty).

## Dialogue topics
Town NPCs can offer an "ask about..." menu built from live world state, via one script command:

```
df_topics("OW: Sentinel City",
  :greeting => "The crier pauses his round for you.",
  :rumors   => ["A town-flavour line.", "Another one."])
```

`here` is the town's overworld event name (the same string a guild uses as its `:ow`). The menu offers **Any
work?** (guilds/orders that post work here, and your standing with them), **Directions** (compass bearing + days
on foot to the other towns), and **Rumours** (the `:rumors` lines mixed with faction/main-quest state). The logic
is in `src/systems/dialogue.rb` (`DF::Topics` + the `df_topics` interpreter method); keep any new line inside the
~44-char message window. It's currently wired into the capital criers and a Gothway townswoman — to give another
NPC the menu, replace its `df_say`/lines with a `df_topics` script call and rerun that town's generator (then the
downstream chain). Covered by `src/dev/topics_test.rb` (run in `tools/autotest.sh`).

## Companions (city inns)
Premade recruits live in the city inns (`src/systems/companions.rb`, roster `src/content/companions.rb`).
Each inn has a "Mercenary captain" who shows a rotating hire board, one named standing merc you can hire
directly, and (in Daggerfall/Sentinel/Wayrest) a free story companion. The three capitals also get a few idle
townsfolk. All of this — plus the 41 hireling actors (20–60), 3 story actors (80–82) and the 3 escortee
actors (90–92) used by escort quests — is written by
`tools/data/make_companions.rb`, which must run **after** the town/city generators and `make_overworld.rb`
(they rebuild the inn and city maps). Rerunnable: it rewrites the companion actors and replaces "CO: " events.

```
bash tools/datatool.sh tools/data/make_companions.rb
```
Edit the roster (who, which class/race, wage, home city, story gates) in `src/content/companions.rb`, not in
the editor. The self-test `src/dev/companions_test.rb` runs in the autotest and fails on `COMPANION FAIL`.

## Release (Phase 8)
Encrypted builds don't include `src/`. Before encrypting, the `src/` files must be
baked into the Script Editor (a `bake` command for rvscripts.py is planned), and the
`dev/` scripts removed from the load order. Also delete map 8 "DEV: Test Room" and the
"DEV: Test Room crystal" event in Gothway Inn.
