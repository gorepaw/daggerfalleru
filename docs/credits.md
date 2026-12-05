# Credits & Licenses

Every third-party script and asset goes here when it's added. Copy this list
into the in-game credits before release.

## Scripts

| Script | Author | Source | Terms |
|---|---|---|---|
| Ace Core Engine | Yanfly | github.com/Archeia/YEARepo | Free (incl. commercial), credit required — `src/vendor/yanfly/TERMS.md` |
| Ace Battle Engine v1.22 | Yanfly | same | same |
| Ace Message System | Yanfly | same | same |
| Ace Menu Engine | Yanfly | same | same |
| Ace Save Engine | Yanfly | same | same |
| Party System | Yanfly | same | same |

Local changes to vendor scripts:
- `Ace_Battle_Engine.rb`, `Ace_Save_Engine.rb`: re-encoded to UTF-8 (originals were Shift-JIS / partly corrupted comments). No code changes.
- `Party_System.rb`: `MAX_BATTLE_MEMBERS` 5 → 4.

## Graphics / Audio

| Asset | Author | Source | Terms |
|---|---|---|---|
| RPG Maker VX Ace RTP | Enterbrain/KADOKAWA | bundled RTP | RTP license (requires a legit copy of VX Ace) |
| `Data/WorldClimate.rvdata2` (climate grid) | Bethesda Softworks | converted from `ARENA2/CLIMATE.PAK`, The Elder Scrolls II: Daggerfall (freeware) | Bethesda's freeware terms, noncommercial |
| `src/data/df_careers.rb` (career data) | Bethesda Softworks | generated from `ARENA2/CLASS*.CFG` | same |
| `src/data/df_monsters.rb` (monster data) | Bethesda Softworks | `ARENA2/MONSTER.BSA` + combat table from Daggerfall Unity `EnemyBasics.cs` (MIT, values from FALL.EXE) | same |
| `src/data/df_factions.rb` (faction data) | Bethesda Softworks | generated from `ARENA2/FACTION.TXT`; rank titles from `FALL.EXE` | same |
| `Graphics/Pictures/WorldMap_*.png` | Bethesda Softworks | converted from the ARENA2 travel-map images (`TRAV0I00.IMG`, `TRAV0I01.IMG`) | same |

## References (no code copied)

| What | Source |
|---|---|
| Fast-travel time formula reimplemented in `calendar.rb` | Daggerfall Unity, `TravelTimeCalculator.cs` (MIT), github.com/Interkarma/daggerfall-unity |
| To-hit, damage, armor and material rules reimplemented in `combat.rb` | Daggerfall Unity `FormulaHelper.cs`, `DaggerfallUnityItem.cs`, `EnemyEntity.cs` (MIT) |
| Skill advancement, level formula, starting skill rolls reimplemented in `skills.rb` | Daggerfall Unity, `FormulaHelper.cs`, `PlayerEntity.cs`, `SkillsRollout.cs`, `DaggerfallSkills.cs` (MIT) |
| Reputation propagation, guild rank requirements and the 28-day rank check reimplemented in `factions.rb` | Daggerfall Unity `PersistentFactionData.cs`, `Guild.cs`, `GuildManager.cs` (MIT) |
