# Systems — Decisions Log

Record each system decision here with the date, so the spec stays the source of truth.

## Decided
- **2026-12-06 — Shop economy: pricing by town, standing and skill** (`src/systems/economy.rb`). Shops override the
  buy price (`Window_ShopBuy#price`, so display and charge agree) and sell price (`Scene_Shop#selling_price`). No
  haggling minigame — the Mercantile skill and the player's legal reputation ("People of <region>" faction) *are*
  the negotiation, so trading rewards both. Buy = base × town markup × standing (0.90 loved … 1.25 hated) ×
  mercantile (±20% across 0–100), clamped 0.70–1.75. Sell = base × town markup × ratio, ratio = 0.40 + skill +
  standing, clamped 0.25–0.60 so same-shop sell is always below buy. Town markup comes from the shop's map id
  (Gothway 1.15 frontier village, Sentinel 1.10, Daggerfall 1.00, Wayrest 0.95 trade city; anywhere else 1.00) — no
  event data changes, the override reads live state when a shop window opens. Mercantile already rises on each
  buy/sell (`skills.rb`). Guarded by `src/dev/economy_test.rb`.
- **2026-12-06 — Shop stock tiers by town** (`forge_goods`/`ranged_goods` in `tools/data/map_lib.rb`, wired into the
  four city generators). Each town's smithy and general store stock a material ceiling that fits its wealth and
  gates progression by geography: Gothway iron–steel (frontier village); Daggerfall adds **silver** (so the capital
  is where you first gear up to fight ghost/undead dungeons); Sentinel reaches elven/dwarven (exotic desert trade);
  Wayrest is the top shop — steel→**mithril**, the only place to buy the mithril tier needed for the late game, and
  it no longer stocks lowly iron. Stores also carry town-appropriate potions (only Wayrest sells the Elixir). The
  silver→daedric gear above each town's ceiling (and all adamantium/ebony/orcish/daedric) stays dungeon loot, so top
  materials remain special.
- **2026-12-06 — Item roster across the full material ladder** (`tools/data/make_items.rb`, rerunnable).
  Combat reads a weapon's dice from a keyword in its name and its material from a material word, so the roster is
  just "`<Material> <Type>`" names: 12 weapon types × 10 materials (iron→daedric) = 120 weapons. This closes the
  gap where only iron/steel existed, so nothing could harm silver-gated monsters (ghosts, vampires) or the mithril
  final boss (Daedra Lord). Iron/Steel are the hand-made templates; silver→daedric are cloned from them with scaled
  attack (+6/tier, display only) and price (×material: iron 1 … daedric 20). Armour (helm/cuirass, atype Plate so the
  material word in the name sets the combat value; plus buckler/round/tower shields) spans the same ladder; defence
  and price scale by tier. The two broken Steel pieces (type unset) are fixed here, the misspelled "Chain Curiass" is
  renamed "Chain Cuirass" (shops reference the baked id, so no city rerun needed), and every battleaxe gets
  `<df_damage: 2-16>` (Daggerfall's War Axe) so it out-hits a plain Axe. A small healing/magicka potion ladder
  (+ Elixir) rounds out stock for the economy pass. Guarded by `src/dev/items_test.rb`.
- **2026-12-04 — Battle view: front view.** Yanfly Ace Battle Engine (front-view mode). No animated actor battlers needed; enemy battler art only.
- **2026-12-04 — Battle party size: 4** (hero + up to 3 companions/hirelings). Yanfly Party System handles reserve members.
- **2026-12-04 — Script stack:** Yanfly Core, Battle, Message, Menu, Save, Party System (see `credits.md`).
- **2026-12-04 — Calendar** (`src/systems/calendar.rb`). Sources: the user's Daggerfall install
  (FALL.EXE string table, CLIMATE.PAK, WOODS.WLD) and Daggerfall Unity's
  `TravelTimeCalculator.cs` for the fast-travel formula (classic keeps it inside the exe).
  - 12 months × 30 days, 7-day week. Names from FALL.EXE, in its order:
    months Morning Star, Sun's Dawn, First Seed, Rain's Hand, Second Seed, Mid Year,
    Sun's Height, Last Seed, Hearthfire, Frostfall, Sun's Dusk, Evening Star;
    weekdays Morndas, Tirdas, Middas, Turdas, Fredas, Loredas, Sundas.
    Date text uses the exe's layout `"%s the %d%s of %s"` → "Morndas the 1st of Morning Star".
  - **Overworld scale:** world map is 320×160 tiles; Daggerfall's world grid is 1000×500,
    so **1 tile = 3.125 world-map pixels**, the same ratio as the original travel map (checked by fitting
    the travel-map image against the WOODS.WLD heightmap).
  - **Minutes per overworld step** = Daggerfall's per-pixel travel time × 3.125, by the climate under
    the player (baked from CLIMATE.PAK into `Data/WorldClimate.rvdata2` by `tools/bake_climate.py`).
    Default mode is cautious + camping out + on foot:

    | Climate | min/pixel | **min/step** | ≈ hours |
    |---|---|---|---|
    | Woodlands / mountain woods / haunted | 121 | **378** | 6.3 |
    | Desert | 126 | **394** | 6.6 |
    | Subtropical | 131 | **409** | 6.8 |
    | Mountain | 135 | **422** | 7.0 |
    | Rainforest / swamp | 145 | **453** | 7.6 |
    | Ocean by ship (any vehicle) | 59 | **184** | 3.1 |

    Modifiers (as in Daggerfall): reckless halves the time; inns instead of camping ×256/300;
    horse ½ base, cart ¾ base. Crossing the whole map on foot (≈320 steps) ≈ 3 months.
  - **Local maps** (towns, dungeons, interiors) don't use steps: the clock runs at Daggerfall's 12×
    time scale (1 game minute per 5 real seconds) while the player is free to move.
    Map note tags: `<overworld>`, `<outdoor>` (day/night tint), `<timeless>`.
  - Night = before 06:00 or from 18:00. Shop hours via `DF.cal.shop_open?(key)`; the table in
    `CalendarConfig::SHOP_HOURS` holds placeholders for now.
  - Start date 12:00, 1st of Morning Star, year 405; which weekday that is is set by `WEEKDAY_OFFSET`.

- **2026-12-04 — Skill-use progression** (`src/systems/skills.rb`), Daggerfall's rules. Replaces the
  roadmap §5 draft (19 groups, ×3/×2/×1). Sources: FALL.EXE (skill names, "Your %s skill has improved."),
  CLASS00–17.CFG (careers, baked into `src/data/df_careers.rb` by `tools/bake_careers.py`;
  CLASS18.CFG is an unused copy of Knight with an invalid skill id and is skipped), and Daggerfall
  Unity's `FormulaHelper.cs` / `PlayerEntity.cs` / `SkillsRollout.cs` for the formulas.
  - 35 skills in FALL.EXE order (that order is the skill id). Every party member has a career:
    class note `<career: Name>`, else a career matching the class name, else Warrior.
  - Start values: primary 28–31, major 18–21, minor 13–16, all others 3–6.
  - Each use tallies 1. At most every 6 game hours, a skill with
    `uses ≥ floor(value × skill_mult × career_mult × 1.04^level × 2/5) + 1` rises by 1 and its uses reset.
    Skill multipliers range from 1 (e.g. Mercantile, Destruction, Archery) to 50 (Running).
  - Level = `floor((level_sum − start_sum + 28) / 15)`, level_sum = primaries + majors − lowest major +
    highest minor. A new character levels after +2 points, then every +15. Battle EXP is ignored.
  - Only one primary skill may go past 95.
  - JRPG mapping of tallies: physical hit → weapon skill (by weapon type: Axe, Short Blade, Long Blade,
    Blunt/Staff → Blunt Weapon, Bow → Archery, none → Hand-to-Hand) + Critical Strike; bows tally every
    shot. Enemy physical attack → Dodging. Magical skill → `<df_skill: X>` note, else Restoration
    (healing) / Destruction (damage). Dash steps on local maps → Running. Shop trade → Mercantile.
    `DF.rest_until(h)` → Medical for injured members. Other skills by script: `DF.tally("Lockpicking")`.
  - VX Ace class curves still decide stats per level. Daggerfall's attributes, HP per level, and
    level-up bonus points come with the class builder.

- **2026-12-04 — Premade classes: all 18 Daggerfall classes**, database slots 2–19 in CLASS00–17 order
  (Mage … Knight). Slot 1 "Advisor" is left alone. Written by `tools/data/make_classes.rb` from
  `DF::CAREERS`; rerun it after `tools/bake_careers.py` or after changing the mapping.
  - Params: ATK=STR, DEF=END, MAT=INT, MDF=WIL, AGI=SPD, LUK=LUC, rising linearly from the class value at
    level 1 to 100 at level 99 (same scale as Advisor). Daggerfall's AGI and PER go in the note for later.
  - MHP: 25 + HP/level at level 1, then +0.75 × HP/level + (END/10 − 5) per level (Mage 31→649,
    Barbarian 50→2130). MMP: INT × the class's spell point multiplier (Sorcerer 3.0, Mage 2.0 … fighters 0.5).
  - Equipment: every weapon/armor/shield type the class isn't forbidden (Staff counts as Blunt; Kite
    shields have no armor type yet). Expert weapons, forbidden materials, attack bonus/phobia vs enemy groups,
    spell absorption, regeneration and special abilities are kept as `<df_...>` note tags for later systems.
  - Skill types: Communication for everyone; the rest when the class has a matching skill
    (Light Combat ← Short Blade/Hand-to-Hand, Heavy ← Long Blade/Axe/Blunt, Ranged ← Archery,
    each magic type ← its school, Sneak ← Stealth/Backstabbing, Pickpocketing ← Pickpocket).
  - Tolerances: resistant 50%, low tolerance 150%, critical weakness 200%, immune = state resist / 0%.
    Fire/Frost/Shock/Magic → Fire/Ice/Lightning/Arcane elements; Poison/Paralysis → states 2/7.
    Disease has no state yet (note tag).

- **2026-12-04 — Combat uses Daggerfall's formulas** (`src/systems/combat.rb`; full rules in its header).
  Applies to every physical HP-damage skill; the skill's formula box is ignored (`<df_damage_mult: x>` scales).
  Magic and items keep VX Ace formulas for now.
  - To hit = weapon skill + target armor at a random body part + LUC/AGI differences/10 − target Dodging/4
    + Critical Strike bonus + expert level + material×10 + 40 vs monsters − 50, clamped 3–97%.
  - Damage = weapon dice + (STR−50)/5 + material + expert bonus; monsters roll 1–3 attacks at 50% each.
    Weapons below a monster's minimum material (silver for ghosts, etc.) do 0. VX guard/PDR still apply.
  - Actor armor: 100 per body part minus 5 × armor value; helm = head, body armor = arms/chest/legs/feet,
    shields by type. Dice/material/armor come from item names (`Iron Longsword`), overridable by note tags.
    Equipment ATK/DEF/AGI params don't affect physical combat; STR/LUC come from the class's base params.
  - Enemies: `<df_monster: Name>` (41 Daggerfall monsters in `src/data/df_monsters.rb`, baked by
    `tools/bake_monsters.py` from MONSTER.BSA + Daggerfall Unity's EnemyBasics.cs), `<df_class: Name>`
    (human enemy at the leader's level), or untagged (derived from params: damage 1..ATK/4, armor 60−DEF).
  - Database: Daggerfall monsters in enemy slots 25–65 (RTP battlers as placeholders), tier troops 11–25
    (T1 lv1–3 … T5 lv16+). Your enemies 1–24 and troops 1–10 are unchanged and use the untagged rules.
  - Feel at level 1 (iron bow, Archery 19, untagged Advisor class): 18% to hit a Rat, 3–15 damage; a Rat
    lands ~1 damage per attack. Two rats took 74 turns; two Orcs won. That is Daggerfall's early game.

- **2026-12-04 — Party** (`src/systems/party.rb`). Yanfly Party System keeps the 4-member battle party and
  reserves. Story companions join free (`DF.join(id)`); hirelings cost a daily wage (`DF.hire(id, wage)`):
  first day paid on hiring, then charged each in-game midnight for every day passed (rest and travel too),
  cheapest first; a hireling you can't pay leaves. Max 3 hirelings; they join at the leader's level.
  Wage amounts per guild/rank come with the faction system.

- **2026-12-05 — Companions** (`src/systems/companions.rb`, roster in `src/content/companions.rb`, actors +
  inn events by `tools/data/make_companions.rb`). Premade recruits scattered in the city inns, on top of the
  party/hire system. 41 paid hirelings — 2–3 per Daggerfall class across the 8 races, each with a home-city
  inn (Gothway, Daggerfall, Sentinel, Wayrest); actors 20–60, RTP graphics as placeholders.
  - **Hire board** (`df_hire_board(city)`): a "Mercenary captain" NPC in each inn shows a rotating few of that
    city's pool (`SHOW_PER_CITY` = 4, reshuffling every `ROTATE_DAYS` = 3 days, deterministic by day × city).
    Different cities show different faces, so travelling turns up new hands. Already-hired mercs drop out.
  - **Standing mercs** (`df_recruit(key)`): one named martial hireling stands in each inn to hire directly;
    hidden (self switch A) once hired.
  - **Story companions** (`df_companion(key)`, actors 80+): free joins with a gate — Edric (Knight, Daggerfall,
    needs any guild membership), Saffir (Healer, Sentinel, no gate), Vael (Nightblade, Wayrest, needs the main
    quest active). Join via `DF.join`, no wage; hidden once joined.
  - Hirelings and story joins walk with the party as followers, which is the hook escort quests will use.
  - No new switches/variables: gates read party membership and switch 21 (main quest). Self-test
    `src/dev/companions_test.rb` (`COMPANION FAIL` in the autotest).

- **2026-12-06 — Crime & the law** (`src/systems/crime.rb`, `tools/data/make_crime.rb`). Skill-checked criminal
  acts and their consequences, modelled on Daggerfall. **Legal reputation** is the "People of <region>" faction's
  rep (518 Daggerfall/Gothway, 523 Sentinel, 526 Wayrest), so it rides the faction system; the **bounty** (gold
  owed) is a per-region hash on the party. Only *witnessed* crimes count. Interpreter helpers wired into town
  events: `df_pickpocket(region)` (Pickpocket check; a failed lift is always felt, a success may be seen),
  `df_breakin(region)` (Lockpicking check to force a locked house with no interior — loot on success, a crime if
  seen), and `df_watch(region, :line => ...)` on guards (accosts a wanted player, else says their line). Getting
  caught runs `df_arrest`: pay the fine, surrender (a timed jail stay that advances the clock), resist (a guard
  battle — enemy 100 City Guard, troop 56, in the "CRIME: Guard Battle" common event, since a real battle must be
  an event command not a script), or run (a Running check). Wired into Daggerfall (houses Morten/Ashby, gate
  guards, a market mark), Sentinel and Wayrest (gate guards, a merchant mark; Wayrest house Windel) and the
  Gothway east gate. Covered by `src/dev/crime_test.rb` (29 checks incl. every arrest branch).
  - **Bug fixed in passing:** `make_sentinel.rb` never assigned `city.events`, so Sentinel City had been saving
    with **none** of its 15 exterior events (doors, gate, guards, NPCs) — only downstream companion townsfolk
    survived, leaving the city effectively unenterable. Added the `city.events = {}` assignment the other two
    capital generators already had.

- **2026-12-05 — Dialogue topics** (`src/systems/dialogue.rb`). A reusable "ask about..." menu any town NPC can
  offer via one script call, `df_topics("OW: <town>", :greeting => ..., :rumors => [...])`. Three topics, all from
  live state: **Any work?** names the guilds/orders that post work in this town (`DF::QuestGen::GUILDS` whose `:ow`
  matches) and whether you're a member / have unfinished work; **Directions** gives a compass bearing and rough
  days on foot to the other towns (overworld positions via `DF::QuestGen.ow_pos`, travel via `round_trip_days`);
  **Rumours** mixes the NPC's own flavour lines with the player's faction standing and whether the main quest is
  underway. Temples aren't in `GUILDS`, so "any work?" correctly lists only contract guilds. Wired into the town
  criers of Daggerfall/Sentinel/Wayrest and a Gothway townswoman (their old proclamations became the `:rumors`
  pool). Lines are kept inside the ~44-char message window; `qgen`-style width and menu-drive checks live in
  `src/dev/topics_test.rb`.

- **2026-12-05 — Guild halls & temples in the capitals.** Each regional capital gets a guild district built by
  extending its city generator; the cities were widened eastward (Daggerfall 60→72, Sentinel 40→52, Wayrest 50→64)
  so the south gate and arrival (and therefore the overworld entrances) stay put. New halls:
  - **Sentinel** (`make_sentinel.rb`, maps 44–46): Thieves Guild (faction 42, Guildmistress Nadiza, lockpicking
    practice), Temple of Zenithar (deity 22, healing/donate/join), Knights of the Flame (faction 410, Knight
    Commander Volkan, long-blade drill).
  - **Wayrest** (`make_wayrest.rb`, maps 47–49): Dark Brotherhood (faction 108, the Speaker, an unmarked
    Sanctuary, backstabbing practice), Temple of Mara (deity 24), Knights of the Rose (faction 409, Knight
    Commander Elspeth).
  - **Daggerfall** (`make_daggerfall.rb`, maps 50–51; the Mages Guild below is also here): Temple of Kynareth
    (deity 35), Knights of the Dragon (faction 368, Knight Commander Dorian).
  Guild-type halls (thieves/brotherhood/knightly) follow the Fighters-Guild pattern — a guildmaster running
  `df_contract_report(id) || df_guildmaster(id)`, a `df_contract_board(id)` board, a member, and a training
  device — and are registered in `content/quest_spots.rb` with faction-flavoured templates that reuse the shared
  dungeon quest spots. Temples follow the Temple of Arkay pattern (healing free for members / 20 gold otherwise,
  50-gold donation for +2 rep, join via `df_guildmaster(deity)`) and have no contract board. `qgen_test` checks
  that guilds 42, 410, 108, 409 and 368 are registered with templates.

- **2026-12-05 — Mages Guild** (faction 40). A second guild hall: map 43 "Daggerfall Mages Guild", a building
  in Daggerfall City built by `tools/data/make_daggerfall.rb` (Magister Vanicia Dulin for join/rank and
  `df_contract_report(40) || df_guildmaster(40)`, a contract board `df_contract_board(40)`, a study desk that
  drills Destruction for 2 hours, a guild mage for flavour). Joining needs magic skills (the faction system's
  per-guild skill gate). It has no handmade contracts, so the board posts generated ones straight away:
  `content/quest_spots.rb` registers guild 40 with mage-flavoured slay/fetch/deliver templates
  (`:guilds => [40]`) that reuse the same dungeon quest spots. Verified in `qgen_test` (generates a valid
  contract from a mage template using a real spot).

- **2026-12-04 — Factions** (`src/systems/factions.rb`; full rules in its header). All 365 factions of
  Daggerfall's FACTION.TXT (`src/data/df_factions.rb`, baked by `tools/bake_factions.py`) with their starting
  rep, allies, enemies and hierarchy. Rep −100…100. Rules follow Daggerfall Unity's PersistentFactionData/Guild.cs.
  - `DF.change_rep(id, n, true)` propagates like Daggerfall: allies +n/2, enemies −n/2, and the faction's whole
    tree (full for itself and its root, half for the rest). Plain `DF.change_rep(id, n)` touches one faction.
  - Guilds: Fighters, Mages, Thieves, Dark Brotherhood, every knightly order and the 8 temples (temple orders
    count as their god). 10 ranks with FALL.EXE titles. Rank r needs rep ≥ 10r plus one guild skill at
    22/23/31/39/…/87 and another at 4/5/9/13/…/37 (party leader's skills). Rank is rechecked at most every
    28 days when you talk to the guildmaster: promote, demote, or expel below rep 0.
  - Events: script command `df_guildmaster(41)` runs the whole join/rank/leave talk. Conditions use
    `DF.member?(41)`, `DF.guild_rank(41) >= 3`, `DF.rep(41) >= 20`, or the mirror variables (docs/ids.md).
  - FACTION.TXT has #77 twice; the bake keeps the first ("The Guildmaster", Thieves Guild).

- **2026-12-04 — Quest journal** (`src/systems/quests.rb`; script calls in its header). Quests have a key, title,
  optional giver/faction, a dated log, and an optional deadline in in-game days counted from the start
  (Daggerfall's "you have N days"). Passing the deadline fails the quest on its own during any time skip.
  `:done_rep`/`:fail_rep` change the faction's rep with Daggerfall propagation when it ends; gold and item
  rewards stay in the event. "Journal" sits before Save in the menu: Active (nearest deadline first) and
  Finished (newest first) tabs, switched with Left/Right or Q/W. Quest state lives in the save, not in switches.

- **2026-12-05 — Class pick and character sheet** (`src/systems/character.rb`).
  - `df_choose_class` (script command) lists the 18 careers with the CFG data (HP/level, advancement, attributes,
    skills, forbidden gear, specials). Picking one changes the class (level kept), rerolls the starting skills and
    heals. `df_choose_class(id, true)` picks for actor `id` and allows cancel.
  - "Character" replaces Status in the menu (`REPLACE_STATUS`): header with HP/MP and progress to the next level
    (skill points out of 15), then Attributes + guilds and Skills (primary/major/minor/misc) pages.
  - Daggerfall's bonus-point and skill-adjust steps of character creation are left for the class builder (Phase 5).

- **2026-12-05 — Opening: Privateer's Hold** (map 3, generated by `tools/data/make_privateers_hold.rb`). New games start here.
  - The layout and all text are original (not Daggerfall's dungeon blocks or intro). Intro: shipwreck in a storm, name entry, `df_choose_class`.
    Story text is a placeholder until the main-quest outline exists (Phase 1).
  - Route: wreck cove → grotto (clue) → rat cave → cellar hub → bunkroom (imp guard, captain's key, armor, bed) → storeroom →
    locked gate → stair hall → Gothway Garden's west gate. Quest `ph_escape` in the journal from the intro to the exit.
  - Starting gear: the sea chest gives the iron weapon matching your best weapon skill that your class may use, and equips it;
    the footlocker gives leather (or apprentice's) body armor and helm and fills empty slots.
  - The bunkroom imp can't be hurt by iron (Daggerfall's minimum material for imps is steel). The drowned sailor's note says
    so, the storeroom chest gives the steel version of your weapon, and touching the imp with only iron warns you first
    (Fight anyway / Back off). At level 1 the imp is still the hardest fight (12–26 turns for a Warrior, sometimes a loss).
  - Visible enemies, no random encounters. Touch to fight; you can run (you step back). Losing isn't game over: you wake in the
    cove with full HP and the enemy stays.
  - The exit goes to the overworld (Privateer's Hold marker at 34,50 on WorldMap2).

- **2026-12-05 — Gothway Garden** (maps 5, 6, 9–12, generated by `tools/data/make_gothway.rb`). Replaces the old test town and inn.
  - Original layout and text. Hedge-walled town, west gate (from the hold) and east gate (travel placeholder), cobbled square.
  - Services: inn room 10 gold (sleep 8 hours) and rumors; general store (potion, iron dagger/staff/bow, clothes, leather);
    smithy (iron and steel weapons, chain/iron armor, shields); Temple of Arkay healing (free for members, else 20 gold),
    50-gold donation (+2 rep), joining via `df_guildmaster(21)`; Fighters Guild via `df_guildmaster(41)`, training post
    (drill your weapon skill, 2 hours).
  - Shop doors follow `DF::CalendarConfig::SHOP_HOURS` (store/smithy :default, guild :guild); outside hours the door is locked
    with a sign. Inn and temple are always open. This settles "real shop hours" for town buildings.
  - The smithy doesn't sell Steel Helm/Cuirass until their database types are fixed (`docs/editor_todo.md`).

- **2026-12-05 — Guild contracts** (`src/systems/contracts.rb`, content in `src/content/gothway_contracts.rb`).
  - Handmade contracts per guild, offered one at a time on the guild's board to members of high enough rank. Taking one
    starts a journal quest with a deadline; the targets are events shown only while the contract's switch is on (new
    `:switch` quest option). Beat them all (and hold the hand-in item, if any), then report to the guildmaster for gold and
    rep. A failed (expired) contract is posted again and keeps the kills already made. Losing a contract fight wakes you
    in the temple, not a game over.
  - Gothway Fighters Guild: Rats in the Store Cellar (Apprentice, 3 days, 30 gold, +5), An Orc in the Orchard (Apprentice,
    5 days, 60 gold, +5), Smugglers in the Hold (Journeyman, 7 days, 120 gold, +8, bring the ledger). Two contracts give the
    10 rep that Journeyman needs.
  - Change from Daggerfall: finishing a quest for your guild makes the rank review due at once
    (`DF::Factions.review_due`), instead of waiting out the 28 days. Without it the slice's second rank is out of reach.
  - The orchard was first meant for spriggans. A level 1 Warrior with steel won 1 fight in 16 (armor −4 means hits rarely land), so the
    contract uses an orc. Spriggans are for later, or for players with good weapon skills.
  - Smugglers are the first `<df_class>` human enemies used in content (Burglar and Rogue, at the player's level).

- **2026-12-05 — Main quest arc** (`src/systems/main_quest.rb`, content in `src/content/main_quest.rb`).
  Adapted from Daggerfall's S0000xxx.QRC quest files (read from the Steam install) with original dialogue
  rewritten to match the JRPG format.  The game's binary QRC message blocks provided the authentic NPC
  speech, letter text, and quest journal entries that were adapted here.
  - **Structure: 3 acts, 27 arc stages, 7 endings.**
    - Act 1 "The Ghost of Lysandus" (stages 0–11): Privateer's Hold escape → Brisienna briefing →
      three parallel court quests (Lhotun/Sentinel, Morgiah/Wayrest, Aubk-i/Daggerfall) → Medora's
      curse → Mynisera and the Emperor's letter.
    - Act 2 "The Murder" (stages 12–19): Underking's agents → Barenziah's biography → the Dust of
      Restful Death → Lysandus' true tomb → Lysandus names Lord Woodborne → confront Woodborne.
    - Act 3 "The Totem" (stages 20–26): recover the Emperor's letter from Gortwog → Brisienna asks
      for the Totem → Castle Daggerfall treasury → choose who gets the Totem (7 factions) →
      Nulfaga sends you to the Mantellan Crux → touch the Mantella → ending.
  - **Seven endings** (who you give the Totem to): Emperor (Brisienna/the Empire), Gortwog (Orsinium),
    Queen Akorithi (Sentinel), King Gothryd (Daggerfall), King Eadwyre (Wayrest), Mannimarco
    (King of Worms), The Underking.  Each has unique ending text.  Lore note: in Daggerfall canon
    all endings happen simultaneously via the "Warp in the West" Dragon Break.
  - **State machine:** `DF::MainQuest.stage` / `.advance(sym)` / `.past?(sym)` / `.totem_holder`.
    Switch 21 = arc active; variable 8 = numeric stage index.
  - **NPC dialogue:** `df_mq_talk(:npc)` runs the talk block for each main-quest NPC.  The block checks
    the arc stage and runs the right dialogue path, using the standard `df_say`/`df_choose` helpers.
    Letters are delivered with `df_mq_letter(:key)`.
  - **Quest journal:** each major beat starts a standard `DF.quest_start` quest with journal text.
    Deadlines are set where appropriate (Morgiah's letter: 30 days, Lhotun: 60 days, etc.).
  - **Locations needed** (hand-built maps, Phase 5+): Castle Daggerfall (interior, treasury), Castle
    Wayrest, Castle Sentinel, Orsinium Hall, Shedungent, Direnni Tower, Scourg Barrow, Castle Llugwych,
    Woodborne Hall, Lysandus' true tomb (Menevia), the Mantellan Crux.  The Gothway Garden inn works
    for the Brisienna meeting (Phase 3).
  - **Adaptation from Daggerfall:** some quests were trimmed (Elysana's robe/trap, the painting fetch)
    or folded into other beats to avoid fetch-quest padding.  The core mystery, political intrigue and
    all 7 endings are preserved.  Dialogue is rewritten but keeps the original tone; several key lines
    are taken directly from the QRC files (Nulfaga's mad ramblings, the Totem's speech, Gortwog's
    letter, Lysandus' "WOODBORNE...").

- **2026-12-05 — Travel: walkable overworld only, no fast travel.** The 320×160 overworld map IS the travel
  system. Each step costs time based on climate (see Calendar above). There is no fast-travel menu, no
  discovered-locations map, and no teleportation. All location entrances are overworld events with
  Enter/Leave choices. Hold, town and orchard exits all go through the overworld
  (`tools/data/make_overworld.rb`).

- **2026-12-06 — Overworld geography reconciled + the Iliac Bay boat.** Entrance coordinates were placeholders
  clustered in one corner; they now use the canonical tile positions from `docs/main_quest_locations.md` /
  `docs/worldmap_capitals.md` (Daggerfall 66,68 · Wayrest 274,78 · Sentinel 127,109 · Direnni 229,65 · …). Two
  regions had never been painted (black/blocked void): the NW Daggerfall landmass and the East Wayrest/Menevia
  coast — now filled (`tools/data/paint_overworld_land.rb`), leaving the bay as sea. The map is three landmasses:
  the High Rock **continent** (Hold, Daggerfall, Wayrest, Woodborne, Lysandus, Shedungent, Orsinium), **Sentinel's**
  southern landmass (Sentinel, Underking's Crypt, Scourg Barrow) and the **Isle of Balfiera** (Direnni Tower).
  The continent is one foot-connected mass (`carve_overworld_roads.rb` is sea-aware and never bridges water).
  - **A drivable boat, not fast travel.** The bay is crossed by **piloting the ship yourself**
    (`tools/data/make_boat.rb`): you board at the Daggerfall quay and steer it over the open sea to any coast
    (the sea is one ship-passable body of ~18k tiles). No dock menu, no teleport — consistent with the
    walkable-overworld / no-fast-travel rule. The ship is left unplaced until **main-quest stage
    `:aubki_nulfaga`** (right after the Daggerfall court), when a parallel overworld event berths it at the quay;
    this timing is required because Medora at Direnni Tower (stage `:medora_horn`) is itself across the water.
    Verified end-to-end by `tools/worldtest.sh` (`src/dev/world_test.rb`), which boards, sails and disembarks.

- **2026-12-05 — Quest generator** (`src/systems/quest_gen.rb`, spots registered in `src/content/quest_spots.rb`,
  spot events placed by `tools/data/make_quest_spots.rb`). Generated guild quests reuse existing dungeons —
  no separate dungeon pool. Each dungeon has pre-placed "quest spot" events (enemies) that the generator
  activates via switches when a quest is taken.
  - **Places:** each place (dungeon or town inn) registers its map, display name, overworld event (`:ow`,
    nil = next to the guild's town), tier and spots. Guild rank r is offered places up to tier r + 2.
    Tier 1: Privateer's Hold, Barrowmere Crypt, the Daggerfall/Sentinel/Wayrest inns. Tier 2: Shedungent.
    Tier 3: Underking's Crypt, Direnni Tower. Tier 4: Castle Llugwych, Scourg Barrow. Main-quest-only
    places (Lysandus' Tomb, Woodborne Hall, the treasury, the Crux) and Orsinium are left out.
  - **Kinds** (a spot has one; templates are per kind): slay (beat the creature), fetch (open a chest, hand
    the Recovered Goods to the guildmaster), rescue (free a captive), deliver (carry a Sealed Parcel, given
    on accepting, to a contact in another city's inn), and **escort** (2026-12-05): reach the person at the
    spot and they join as a follower (a generic escortee actor from the companions pool, renamed to the
    target and levelled to the leader); walk them back to the guild hall — the guildmaster report is the
    drop-off, and paying out dismisses them. Reuses the companion/follower system (`systems/companions.rb`).
  - **2026-12-05 — Distance sets deadline and pay.** Round trip = the straight overworld line from the
    guild's town to the place, each tile costed at Daggerfall's on-foot camping rate for its climate,
    there and back, in whole days. Deadline = 3 days + round trip; gold = template base + rank bonus +
    12 per travel day. One overworld step is about 6 game hours on foot, so a far place gets 2+ weeks.
  - **Variety:** the kind is picked first (not the same kind as last time when there's a choice), then a
    spot of that kind; the last 4 spots used and spots in use by another active quest are skipped.
  - **Saved:** generated contracts live in `$game_party.df_qgen_contracts` (handmade ones stay in
    `DF::Contracts::LIST`; `DF::Contracts.all` joins both). A failed generated contract is dropped, not
    posted again; done and failed ones are pruned when the next one is generated, along with any parcel or
    goods no active contract needs.
  - **Flow:** the board offers handmade contracts first; when none are left it calls
    `DF::QuestGen.maybe_generate(guild)`. Accepting turns on the spot's switch (shows its event) and clears
    its self-switch A. Slay spots call `DF::QuestGen.spot_kill(key)` after the fight; the others call
    `df_qgen_spot(key)`, which checks the goal (parcel held), credits it and hides the event.
  - **Switches 404–427** are the 24 spots (incl. 3 escort); see `docs/ids.md`. Self-test: `src/dev/qgen_test.rb` (in autotest).

## Open
- Monster special attacks (poison/disease/paralysis on hit), monster spells, human enemy equipment
- Daggerfall's spell/magic formulas (magic skills still use VX Ace formulas)
- Holidays (FALL.EXE has a holiday name table next to the month names; pull it when needed)
- Damage formulas and economy targets
- Rank services (what each guild rank unlocks), rival-guild rep, regional legal rep and bounty
