# Switch & Variable ID Reservations

Claim IDs from the matching range and record each one here when you use it,
so events and scripts never collide. Scripts should read IDs from constants
(`DF::IDS`) rather than hard-coding numbers.

## Ranges

| Range   | Switches                 | Variables                                    |
|---------|--------------------------|----------------------------------------------|
| 1–20    | System & debug           | Calendar (minute, hour, day, month, year, weekday) |
| 21–100  | Main quest               | Faction reputation (one per faction)         |
| 101–200 | Region 1 side quests     | Faction rank                                 |
| 201–300 | Region 2 side quests     | Regional legal rep & bounty                  |
| 301–400 | Region 3 side quests     | Quest generator scratch (target, location, reward, deadline) |
| 401–500 | Guild quest lines        | Temporary / scratch                          |
| 501+    | Misc & world state       | Misc                                         |

## Assigned

### Switches
| ID | Name | Used by |
|----|------|---------|
| 1  | Clock paused (ON = time stops) | `systems/calendar.rb` |
| 2  | Night (mirror, 18:00–05:59) | `systems/calendar.rb` |

### Variables
Calendar variables are **read-only mirrors** of `DF.cal`. Change time with
script calls (`DF.cal.advance(min)`, `DF.cal.rest_until(hour)`), not by setting them.

| ID | Name | Used by |
|----|------|---------|
| 1  | Minute (0–59) | `systems/calendar.rb` |
| 2  | Hour (0–23) | `systems/calendar.rb` |
| 3  | Day of month (1–30) | `systems/calendar.rb` |
| 4  | Month (1–12) | `systems/calendar.rb` |
| 5  | Year | `systems/calendar.rb` |
| 6  | Weekday (0 = Morndas … 6 = Sundas) | `systems/calendar.rb` |
| 7  | Days since game start (deadlines) | `systems/calendar.rb` |
| 21–32 | Reputation mirror (−100…100): 21 Fighters, 22 Mages, 23 Thieves, 24 Dark Brotherhood, 25 Akatosh, 26 Arkay, 27 Dibella, 28 Julianos, 29 Kynareth, 30 Mara, 31 Stendarr, 32 Zenithar | `systems/factions.rb` |
| 101–112 | Guild rank mirror (−1 = not a member, 0–9), same order as 21–32 | `systems/factions.rb` |

| 401 | Scratch: troop id for the test room's random fight | `tools/data/make_test_room.rb` |

### Database entries made by scripts
Generators find these by name, so reruns reuse the same slot. Don't rename them in the editor.

| Kind | ID | Name | Made by |
|------|----|------|---------|
| Item | 2 | Captain's Key (key item) | `tools/data/make_privateers_hold.rb` |
| Troops | 26–28 | PH: Rat, PH: Giant Bat, PH: Imp | `tools/data/make_privateers_hold.rb` |

The hold's events track their state with self switches (and the key item), so they use no global switches or variables.
Gothway Garden (`tools/data/make_gothway.rb`) makes no database entries and uses no switches or variables either.

Faction mirrors are **read-only** too: use `DF.change_rep(id, n)` and `df_guildmaster(id)`.
Every other faction's rep lives only in the script (`DF.rep(id)` in a conditional branch).

> In the editor, set the database **max** for switches and variables high enough
> (e.g. 600 each) before assigning the upper ranges.
