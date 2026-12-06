# Roadmap: Daggerfall JRPG Demake

Working title: **Daggerfalleru** 
Last updated: 2026-12-05

---

## 0. Direction

This is a noncommercial fangame that will require the user supply legally obtained Daggerfall game copy, following the same legal model as Daggerfall Unity/OpenMW.

### Design pillars
1. **Freedom over railroad.** The main quest exists, but the player can ignore it for hours and still have things to do.
2. **Your character, your rules.** Class creation, skill-by-use growth, and factions that remember you.
3. **A living calendar.** Time passes, shops close, quests expire, holidays happen.
4. **JRPG readability.** Turn-based party combat, clear menus, no 15-minute mazes without a map.
5. **Finishable scope.** Ship one complete region before you dream about the next.

---

## 1. Scope strategy

Daggerfall's map was larger than Great Britain. We **won't** match that. We build in layers:

| Layer | Contents | Goal |
|---|---|---|
| **Vertical slice** | Starting dungeon, 1 town, 1 guild, 3 quests, 1 side dungeon, the first main-quest beat | Proves the core loop is fun |
| **Region 1 ("Act 1")** | 3–4 towns, 2–3 guilds, the quest generator, about 8 dungeons, main quest Act 1 | A complete, releasable demo |
| **Full game** | 3 regions, all factions, main quest with 4+ endings | v1.0 |
| **Stretch** | Procedural dungeon stitching, housing, ships, extra regions | Post-1.0 |

**Rule:** a system doesn't move on until it's playable in the vertical slice.

---

## 2. Feature translation table

How each signature Daggerfall-style feature becomes a JRPG feature, and how we build it in VX Ace.
Priority: **P0** = slice, **P1** = Region 1, **P2** = full game, **P3** = stretch/cut candidate.

| Feature | JRPG version | VX Ace approach | Priority |
|---|---|---|---|
| Class creation | Pick a premade class *or* build one: choose 3 primary, 3 major, 3 minor skill groups plus perks and flaws | Custom scene (script) | P0 (premade), P1 (custom builder) |
| Personality quiz that picks a class | Short Q&A in the intro that recommends a class | Events plus variables | P1 |
| Races/backgrounds | 4–6 original peoples with stat bonuses and one passive each | Actor features plus a script for the chosen background | P1 |
| Use-based skill growth | Weapon/magic/stealth/speech skills gain XP when used. Character level-ups come from skill gains, not kills | Script hooks on action execution | P0 |
| Solo hero | Protagonist plus up to 3 companions (story recruits and paid hirelings from guilds) | Party management script | P0 |
| Factions and ranks | Guilds, temples, knightly orders, noble courts. Rep from −100 to +100, ranks unlock services and quests | Variables plus faction script and common events | P0 (1 guild), P1 (all) |
| Procedural quests | Guild quest boards build quests from templates (fetch, slay, escort, rescue, deliver) with random target, location, reward and deadline | Quest generator script plus a journal | P1 |
| Dialogue "ask about" | NPCs answer topics: directions, rumors, people, work | Custom topic menu (script) or choice-list common events | P1 |
| Enormous dungeons | **Hand-built** main-quest dungeons. Guild quests reuse existing dungeons with pre-placed quest spots that the generator activates | Quest spot events plus the quest generator | P0 (handmade), P1 (quest spots), P3 (room-chunk stitching) |
| Travel | Walkable overworld per region (320×160 tiles). Each step costs time based on climate. No fast travel — the overworld IS the travel system | World map with climate-based time per step | P0 (done) |
| Calendar and time | Day/night, 12 months, holidays, shop hours, quest deadlines | Time script plus screen tint | P0 (basic), P1 (full) |
| Spellmaking | Combine effect, element, power and target into custom spells | Custom scene that creates skills at runtime | P2 |
| Enchanting / item crafting | Add properties to gear (unique per item) | Instance-items script plus custom scene | P2 |
| Lycanthropy and vampirism | Catchable curses with new skills, drawbacks and their own quest lines | States plus actor class swap plus events | P2 |
| Crime and law | Stealing, trespassing, bounties, guards, jail time, regional legal rep | Variables plus events plus a small script | P1 |
| Banking and loans | Deposit, withdraw, letters of credit, loans with interest | Common events plus variables | P2 |
| Housing and ships | Buy a house (storage, rest) or a ship (fast sea travel) | Events | P3 |
| Multiple endings | 4+ endings depending on which faction you hand the McGuffin to | Switches plus the final-act branching | P2 |

---

## 3. Technical foundation

### 3.1 Workflow
- **Version control:** `git init` this folder. Commit the project files, but not `Game.exe` changes, saves (`Save*.rvdata2`) or the encrypted build output.
- **External scripts:** custom Ruby code lives in plain `.rb` files under `src/` and is loaded by one small loader in the Script Editor. That way the code is diffable, reviewable, and editable outside the editor (including by me). Before release, the files get pasted into the Script Editor (or packed) so they're encrypted with the build.

  ```ruby
  # Script Editor > Materials > "▼ Loader" (place above Main)
  module SrcLoader
    DIR = "src"
    def self.run
      File.readlines("#{DIR}/_order.txt").each do |line|
        name = line.strip
        next if name.empty? || name.start_with?("#")
        path = "#{DIR}/#{name}"
        code = File.open(path, "r:UTF-8") { |f| f.read }
        eval(code, TOPLEVEL_BINDING, path)
      end
    end
  end
  SrcLoader.run if File.exist?("src/_order.txt")
  ```
- **Close the editor before** any outside tool touches `Data/*.rvdata2`, or it will overwrite the changes on save.
- **Playtest flags:** keep a debug common event (for example F9 or a hidden map) that sets time, rep, gold and quest state.

### 3.2 Third-party script stack (evaluate in Phase 0)
Pick a small, compatible set and **read each script's terms of use** (some forbid commercial use or require credit).

| Need | Candidates |
|---|---|
| Core fixes and engine base | Yanfly Engine Ace – Core Engine |
| Battle UI | **Decided: front view.** Yanfly Ace Battle Engine (front-view mode). No animated actor battlers needed |
| Menus | Yanfly Ace Menu Engine, Save Engine |
| Party with reserve members | Yanfly Party System |
| Unique items (needed for enchanting) | Hime (Tsukihime) Instance Items |
| Quest journal | Modern Algebra Quest Journal, or a custom one tied to the quest generator |
| Lighting / day-night | Khas Awesome Light Effects or a simple tint-based system |
| Message improvements | Yanfly Ace Message System |

Custom scripts we write ourselves: **skill-use progression, class builder, factions, quest generator,
calendar, dialogue topics, spellmaker.**

### 3.3 ID reservations (keeps events sane at scale)
Reserve ranges now and record them in `docs/ids.md`:

| Range | Switches | Variables |
|---|---|---|
| 1–20 | System and debug | Calendar (minute, hour, day, month, year, weekday) |
| 21–100 | Main quest | Faction reputation (one per faction) |
| 101–200 | Region 1 side quests | Faction rank |
| 201–300 | Region 2 side quests | Regional legal rep and bounty |
| 301–400 | Region 3 side quests | Quest generator scratch (target, location, reward, deadline) |
| 401–500 | Guild quest lines | Temporary/scratch variables |
| 501+ | Misc and world state | Misc |

---

## 4. Phases

Each phase lists **deliverables** and an **exit test**. Don't start the next phase until the exit test passes.
Effort is relative: S = days, M = 1–3 weeks, L = a month or more, at hobby pace.

### Phase 0: Foundation (S)
- [x] `git init`, add a `.gitignore`, make the first commit
- [x] Install the script loader and create `src/_order.txt`
- [x] Choose a battle system: **front view**
- [x] Install the core script stack (Yanfly Core, Battle, Message, Menu, Save, Party)
- [x] Create `docs/` with `ids.md`, `systems.md`, `credits.md`, `dev.md`
- [x] Dev tooling: `tools/rvscripts.py`, error log, automated battle smoke test
- [x] Set the database max for switches and variables (already 999 each)
- [ ] Clean the database: remove unused default actors, classes and enemies, or mark them `(unused)`
- [ ] Rename the placeholder maps, actors and troops that come from the original game's setting

**Exit test:** a new game boots, loads an external `.rb` file that prints to the console, and the battle system works on one test troop.

### Phase 1: Design on paper (M)
- [ ] **World bible:** region names, 3 regions × 3–5 towns, history, gods, 6–10 factions with goals and rivalries
- [x] **Main-quest outline:** 3 acts (Ghost of Lysandus → The Murder → The Totem), 27 arc stages, Lord Woodborne as the killer, the Totem of Tiber Septim and Mantella as the McGuffins, 7 endings by faction choice. Full script: `src/systems/main_quest.rb` + `src/content/main_quest.rb`
- [ ] **Systems spec:** stats, skill list, how skills raise levels, combat formulas, economy targets (what a sword costs and what a quest pays)
- [ ] **Faction sheets:** ranks, rank requirements, services per rank, quest templates per faction
- [ ] **Content budget:** count the maps, NPCs and dungeons Region 1 needs

**Exit test:** someone else can read the docs and explain the game's loop, the main conflict and how leveling works.

### Phase 2: Core systems prototype (L)
Built on throwaway test maps. Ugly is fine.
- [x] **Calendar:** time advances while walking, resting and traveling; day/night tint; weekday names; shop hours (`src/systems/calendar.rb`; fast-travel UI comes in Phase 4, real shop hours with towns)
- [x] **Skill-use progression:** skills gain XP on use, and the character levels up from total skill gains (`src/systems/skills.rb`, Daggerfall's rules)
- [x] **Premade classes:** all 18 Daggerfall classes in database slots 2–19 (`tools/data/make_classes.rb`)
- [x] **Combat tuning:** Daggerfall's to-hit/damage formulas, 41 Daggerfall monsters, 3 troops per tier × 5 tiers (`src/systems/combat.rb`)
- [x] **Party:** protagonist plus recruitable companions, with a hireling wage charged per day (`src/systems/party.rb`)
- [x] **Faction core:** rep variables, rank-up checks, a "talk to guildmaster" flow (`src/systems/factions.rb`, all 365 Daggerfall factions)
- [x] **Quest journal:** shows active and finished quests, with deadlines from the calendar (`src/systems/quests.rb`, "Journal" in the menu)

**Exit test:** on test maps you can join a guild, take a quest, fight, gain skill XP, level up, rank up and see time pass, all without a crash.
Passed 2026-12-05 in map 8 "DEV: Test Room" (`bash tools/roomtest.sh`). Level-ups weren't reached in the short run; the skill and level rules are covered by the skills self-test.

### Phase 3: Vertical slice (L)
Real content, final-ish quality.
- [ ] Opening: intro, class pick, starting dungeon ("Privateer's Hold")
  - [x] Class pick scene: `df_choose_class` script command (`src/systems/character.rb`)
  - [x] Starting dungeon, first pass: map 3 generated by `tools/data/make_privateers_hold.rb` (cove → caves → hold → gate → Gothway Garden), automated walkthrough `tools/holdtest.sh`
  - [x] Intro and dungeon story text: Emperor's charge, the storm, waking in the cave, quest journal entry
  - [x] Exit to the overworld (320x160 world map) instead of straight into Gothway Garden; hold, town and orchard exits all go through the overworld (`tools/data/make_overworld.rb`)
  - [x] **Overworld reachability + the Iliac Bay boat, verified end to end** (`tools/worldtest.sh`, `src/dev/world_test.rb`). Entrances moved to their canonical tile positions (`docs/main_quest_locations.md` / `worldmap_capitals.md`); the two unpainted regions (NW Daggerfall landmass, East Wayrest/Menevia coast) filled in (`paint_overworld_land.rb`); every entrance made standable on its own landmass without paving the sea (`carve_overworld_roads.rb`). The bay is crossed by a **drivable ship** (`make_boat.rb`) — no fast travel — berthed at the Daggerfall quay once the quest leaves the court (stage `:aubki_nulfaga`), required because Medora at Direnni Tower is across the water. The test walks each landmass and pilots the ship between them, entering every beat.
- [ ] Gothway Garden: inn, shops, temple, guild hall, about 10 NPCs with dialogue
  - [x] First pass: town and 5 interiors generated by `tools/data/make_gothway.rb` (inn, store, smithy, Temple of Arkay, Fighters Guild, 16 NPCs), automated walkthrough `tools/towntest.sh`
  - [x] Guild contract board
  - [x] East road goes to overworld via the orchard
- [x] One guild with 3 handmade quests and 2 ranks: Fighters Guild contracts (`src/content/gothway_contracts.rb`): store cellar rats, orchard orc, and smugglers in the hold at Journeyman; automated walkthrough `tools/guildtest.sh`
- [x] One side dungeon: Barrowmere Crypt east of the orchard (`tools/data/make_barrowmere.rb`), skeletal warriors + zombie, loot chests, defeat → Temple of Arkay
- [x] First main-quest beat: letter delivered on arriving in Gothway Garden, Lady Brisienna in the inn gives the briefing (`make_gothway.rb`, `content/main_quest.rb`)
- [ ] Save/load, menus, title screen
  - [x] Character sheet in the menu (attributes, 35 skills, level progress, guilds) and the Journal
  - [x] Title screen with starfield and gold title (`src/systems/title.rb`), save file contents via Yanfly Save Engine
- [ ] **Playtest with 2–3 people** and write down where they got lost or bored

**Exit test:** 45–90 minutes of play that testers say they'd keep playing.

### Phase 4: Content-generating systems (L)
These multiply content, so they matter most for a game like this.
- [x] **Quest generator:** templates × targets × dungeon quest spots × rewards, deadlines, failure states, rep effects. Generated quests reuse existing dungeons (hold, crypt, future main-quest dungeons) with pre-placed quest spots — no separate dungeon pool
  - [x] 4 kinds (slay, fetch, rescue, deliver), 21 spots in 7 dungeons + 3 city inns, tiers gated by guild rank (`src/systems/quest_gen.rb`, `src/content/quest_spots.rb`, `tools/data/make_quest_spots.rb`)
  - [x] Deadline and pay from the overworld round trip; generated contracts saved; no back-to-back repeats; self-test `src/dev/qgen_test.rb`
  - [x] Companions: 41 premade hirelings + 3 story recruits in the city inns, hire board with per-city rotation, free story joins with gates (`src/systems/companions.rb`, `src/content/companions.rb`, `tools/data/make_companions.rb`)
  - [x] Escort quests: reach the person at a dungeon spot, they join as a follower, walk them back to the guild hall for pay (3 escort spots, escortee pool; `:escort` kind in the generator)
  - [x] A second guild: the Mages Guild (faction 40) in Daggerfall City, join/rank + study + generated mage contracts (`make_daggerfall.rb`, templates in `content/quest_spots.rb`)
  - [x] Guild halls & temples in the capitals: Sentinel Thieves Guild (42) + Temple of Zenithar (22) + Knights of the Flame (410); Wayrest Dark Brotherhood (108) + Temple of Mara (24) + Knights of the Rose (409); Daggerfall Temple of Kynareth (35) + Knights of the Dragon (368). Guild/order halls post generated contracts; temples give healing/donate/join (`make_sentinel.rb`, `make_wayrest.rb`, `make_daggerfall.rb`, templates in `content/quest_spots.rb`)
- [x] **Dialogue topics:** an "ask about..." menu (any work? / directions / rumours) town NPCs offer, pulling from live world state — guilds that post work in the town, compass directions + travel days to the other towns, rumours mixed from faction standing, the main quest and town flavour (`src/systems/dialogue.rb`, wired into the criers of Daggerfall/Sentinel/Wayrest and a Gothway townswoman; `src/dev/topics_test.rb`)
- [x] **Crime:** skill-checked pickpocketing and breaking & entering, witnessed-only, with a per-region bounty and legal reputation (the "People of <region>" factions); guards accost wanted players; arrest = pay / jail / resist (a guard battle) / run (`src/systems/crime.rb`, `tools/data/make_crime.rb`, wired into the capitals + Gothway; `src/dev/crime_test.rb`). (Also fixed a latent bug that had left Sentinel City with no exterior events.)
- [x] **Item roster across the material ladder:** 12 weapon types × 10 materials (iron→daedric), helm/cuirass/shields per material, and a healing/magicka potion ladder, so every monster's minimum-material gate has a buyable weapon and shops have gear to stock. Fixed the broken Steel Helm/Cuirass and the "Chain Curiass" spelling (`tools/data/make_items.rb`, `src/dev/items_test.rb`)
- [x] **Shops and economy pass:** buy/sell prices scale with the town (per-town markup), the player's legal reputation and the party leader's Mercantile skill; selling is always below buying in the same shop, and Mercantile rises as you trade (`src/systems/economy.rb`, `src/dev/economy_test.rb`). Shops stock town-appropriate material tiers (Gothway iron–steel → Wayrest steel–mithril), gating gear progression by geography (`forge_goods`/`ranged_goods` in `tools/data/map_lib.rb`, wired into the city generators).

**Exit test:** you can play 2 hours of generated guild work in the slice town without seeing obvious repeats or soft-locks.

### Phase 5: Region 1 production (L+)
- [ ] 3–4 towns, overworld, 2–3 guilds/temples, all faction services for Region 1
- [x] Main quest **Acts 1–3 verified playable** end to end — a scripted playthrough test (`src/dev/main_quest_test.rb`, 56 checks) drives the whole arc from the Privateer's Hold escape to touching the Mantella and the ending. Fixed the real bugs it surfaced: an unreachable Lhotun quest and an unstartable Underking/Barenziah pair (the high-water stage pre-empting `past?` guards — now keyed on quest state); an Act 2 soft-lock where the Dust of Restful Death never finished "preparing" (`:dust_prepared` was never advanced; now a 30-day calendar wait); and two unplaced NPCs — Lady Brisienna's Act 3 totem meeting (which gates all of Act 3) and the optional Underking's agent — now both placed in the Daggerfall Inn. Act 3's totem choice, Mantellan Crux and all seven endings are wired and tested.
- [ ] Custom class builder and personality quiz
- [ ] Races/backgrounds
- [ ] Art pass: settle the visual style (RTP vs custom, see §6)
- [ ] Audio pass: a music theme per region, town, dungeon and battle
- [ ] **Public demo release** (itch.io or similar) to collect feedback

**Exit test:** 6–10 hour demo, no blocker bugs, and feedback collected.

### Phase 6: Advanced systems (L)
- [ ] Spellmaker
- [ ] Enchanting / unique items
- [ ] Lycanthropy and vampirism (curse, powers, drawbacks, cure quest)
- [ ] Banking, loans, letters of credit

**Exit test:** each system works in Region 1 and doesn't break the balance (no infinite gold or one-shot spells).

### Phase 7: Regions 2–3 and the main quest (L++)
- [ ] Remaining regions, towns, factions and dungeons
- [x] Main quest Acts 2–3, faction branching, 4+ endings — script content ready (`content/main_quest.rb` all 3 acts, 7 endings); all dungeon maps built
  - [x] Orsinium (`tools/data/make_orsinium.rb`): Gortwog quests (mq_dust, mq_recover_letter, Barenziah's biography)
  - [x] Scourg Barrow (`tools/data/make_scourg_barrow.rb`): Morgiah letter delivery, Mannimarco
  - [x] Lysandus' Tomb (`tools/data/make_lysandus_tomb.rb`): ghost revelation (mq_tomb)
  - [x] Woodborne Hall (`tools/data/make_woodborne_hall.rb`): boss confrontation, Lord Woodborne (mq_woodborne)
  - [x] Castle Llugwych (`tools/data/make_llugwych.rb`): Underking's cursed relic quest (mq_underking)
  - [x] Daggerfall Treasury (`tools/data/make_daggerfall_treasury.rb`): Totem retrieval + 7-faction choice (mq_totem)
  - [x] Mantellan Crux (`tools/data/make_mantellan_crux.rb`): final dungeon, Mantella + ending (mq_mantella)
- [ ] World state reacts to the ending path (NPC lines, faction leaders, region control)

**Exit test:** every ending reachable in a full run, plus a story-flag audit spreadsheet with no dead branches.

### Phase 8: Polish and release (M–L)
- [ ] Balance pass: full playthroughs as 3 very different builds
- [ ] Bug bash, soft-lock audit (stuck quests, expired deadlines, dead NPCs)
- [ ] Move `src/` scripts into the Script Editor, then encrypt the build
- [ ] Credits for every third-party script and asset, as their licenses require
- [ ] v1.0 release

### Stretch (post-1.0)
Procedural dungeon stitching from room chunks, housing, ships and sea travel, more regions, New Game+.

---

## 5. System specs (first drafts, to refine in `docs/systems.md`)

### Stats
Keep VX Ace's built-in params (MHP, MMP, ATK, DEF, MAT, MDF, AGI, LUK) so all battle scripts still work.
Show them under friendlier names if you like (Strength, Endurance, Intellect, Willpower, Agility, Luck).
Skip a separate 8-attribute layer unless playtests show the need.

### Skills (about 15 groups)
> **Superseded 2026-12-04:** the game uses Daggerfall's 35 skills and level formula. See `docs/systems.md`.
- **Combat:** Blade, Blunt, Axe, Polearm, Archery, Unarmed, Block
- **Magic:** Destruction, Restoration, Illusion, Alteration, Mysticism
- **Stealth:** Sneak, Lockpicking, Pickpocket
- **Social:** Speech, Mercantile, Etiquette, Streetwise (affect prices, rep gains and dialogue options)

Each skill runs from 1 to 100. Using it gives XP, and a skill-up gives "level progress": primary skills count ×3, major ×2, minor ×1.
A level-up raises params according to the class's skill groups.

### Factions (starter list, rename freely)
Fighters' guild, Mages' guild, Thieves' network (hidden), Assassins' network (hidden), 3 temples,
1 knightly order per region, and the noble court of each region.
Rival pairs: raising rep with one lowers it with the other.

### Quest template (generator)
```
type:      fetch | slay | rescue | escort | deliver
giver:     faction NPC
target:    item / enemy troop / NPC
location:  random dungeon from pool OR known town
deadline:  N days (calendar)
reward:    gold + rep (+ item at higher ranks)
failure:   rep loss; some quests fail if target dies
```

---

## 6. Art and audio

- **Start with RTP** (already in place). Don't worry about art extraction from game files before Phase 5. Systems and maps come first.
- Settle the style during Phase 5: Daggerfall assets + compatible free asset packs. Mixing styles is the most common VX Ace art mistake.
- Battle-system choice (front vs side view) decides whether you need animated battlers, which is a large art cost. Decide in Phase 0.
- Track every asset and its license in `docs/credits.md` from day one.

---

## 7. Risks

| Risk | Mitigation |
|---|---|
| Scope blows up (the #1 killer of Daggerfall-like projects) | Strict layers (§1). No new system until the current phase's exit test passes |
| Script conflicts | Small stack, chosen early, plus a test map after every script added |
| Event spaghetti from hundreds of quests | Data-driven quest generator, ID reservations, common events for repeated logic |
| Procedural content feels samey | More templates and more dungeon variety before more dungeons. Mix in handmade quests per faction |
| Burnout | Vertical slice early so the game is fun to play. Small weekly goals |
| Editor overwrites outside changes | Always close the editor before outside tools edit `Data/` |

---

## 8. Next 10 tasks

1. Pick a final, original title and a one-line pitch (it can change later)
2. `git init` and the first commit
3. Install the script loader plus `src/_order.txt`
4. ~~Decide front-view vs side-view battles~~ Done: front view
5. Install and test the Yanfly core stack on a test map
6. Write `docs/ids.md` with the reserved ranges
7. Write a one-page world sketch: 3 regions, 6–10 factions, the main conflict
8. Write the skill list and level-up rule (§5) into `docs/systems.md`
9. ~~Build the calendar script~~ Done: `src/systems/calendar.rb`
10. ~~Build skill-use progression~~ Done: `src/systems/skills.rb`
