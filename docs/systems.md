# Systems — Decisions Log

Record each system decision here with the date, so the spec stays the source of truth.

## Decided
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

## Open
- Skill list and skill-use XP rules (roadmap §5 draft)
- Level-up rule (primary ×3 / major ×2 / minor ×1 draft)
- Holidays (FALL.EXE has a holiday name table next to the month names; pull it when needed)
- Real shop hours per building type
- Damage formulas and economy targets
