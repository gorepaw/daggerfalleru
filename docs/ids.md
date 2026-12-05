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
|    |      |         |

### Variables
| ID | Name | Used by |
|----|------|---------|
|    |      |         |

> In the editor, set the database **max** for switches and variables high enough
> (e.g. 600 each) before assigning the upper ranges.
