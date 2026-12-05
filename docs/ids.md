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

> In the editor, set the database **max** for switches and variables high enough
> (e.g. 600 each) before assigning the upper ranges.
