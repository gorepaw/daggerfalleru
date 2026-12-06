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
| 21 | Main quest active (ON once Brisienna's letter is received) | `systems/main_quest.rb` |
| 401 | FG contract "Rats in the Store Cellar" active (shows the cellar rats) | `content/gothway_contracts.rb`, `make_gothway.rb` |
| 402 | FG contract "An Orc in the Orchard" active (shows the orc) | `content/gothway_contracts.rb`, `make_gothway.rb` |
| 403 | FG contract "Smugglers in the Hold" active (shows the smugglers) | `content/gothway_contracts.rb`, `make_privateers_hold.rb` |
| 404 | Quest spot "QS: Hold vermin" (Privateer's Hold, rats) | `content/quest_spots.rb`, `make_quest_spots.rb` |
| 405 | Quest spot "QS: Hold bat" (Privateer's Hold, giant bat) | `content/quest_spots.rb`, `make_quest_spots.rb` |
| 406 | Quest spot "QS: Crypt skeleton" (Barrowmere Crypt, skeletal warrior) | `content/quest_spots.rb`, `make_quest_spots.rb` |
| 407 | Quest spot "QS: Crypt undead" (Barrowmere Crypt, zombie) | `content/quest_spots.rb`, `make_quest_spots.rb` |
| 408–424 | Quest spots: 408 Hold cache, 409 Crypt captive, 410–412 Shedungent, 413–414 Underking's Crypt, 415–416 Direnni Tower, 417–419 Castle Llugwych, 420–421 Scourg Barrow, 422–424 guild contacts in the Daggerfall/Sentinel/Wayrest inns | `content/quest_spots.rb`, `make_quest_spots.rb` |
| 425–427 | Escort quest spots: 425 Barrowmere Crypt, 426 Shedungent, 427 Castle Llugwych | `content/quest_spots.rb`, `make_quest_spots.rb` |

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
| 8  | Main quest stage index (0–26, numeric mirror) | `systems/main_quest.rb` |
| 21–32 | Reputation mirror (−100…100): 21 Fighters, 22 Mages, 23 Thieves, 24 Dark Brotherhood, 25 Akatosh, 26 Arkay, 27 Dibella, 28 Julianos, 29 Kynareth, 30 Mara, 31 Stendarr, 32 Zenithar | `systems/factions.rb` |
| 101–112 | Guild rank mirror (−1 = not a member, 0–9), same order as 21–32 | `systems/factions.rb` |

| 401 | Scratch: troop id for the test room's random fight | `tools/data/make_test_room.rb` |

### Database entries made by scripts
Generators find these by name, so reruns reuse the same slot. Don't rename them in the editor.

| Kind | ID | Name | Made by |
|------|----|------|---------|
| Item | 2 | Captain's Key (key item) | `tools/data/make_privateers_hold.rb` |
| Troops | 26–28 | PH: Rat, PH: Giant Bat, PH: Imp | `tools/data/make_privateers_hold.rb` |
| Item | 3 | Smuggler's Ledger (key item) | `tools/data/make_privateers_hold.rb` |
| Items | 4–5 | Sealed Parcel, Recovered Goods (key items for generated contracts) | `tools/data/make_quest_spots.rb` |
| Enemies | 66–67 | Smuggler (`<df_class: Burglar>`), Smuggler Chief (`<df_class: Rogue>`) | `tools/data/make_privateers_hold.rb` |
| Troops | 29–30 | GG: Rat, GG: Orc | `tools/data/make_gothway.rb` |
| Troops | 31–32 | PH: Smuggler, PH: Smuggler Chief | `tools/data/make_privateers_hold.rb` |
| Troops | 33–34 | BM: Skeletal Warrior, BM: Zombie | `tools/data/make_barrowmere.rb` |
| Troops | 35–36 | SH: Imp, SH: Spider | `tools/data/make_shedungent.rb` |
| Troops | 37–38 | UC: Skeletal Warrior, UC: Zombie | `tools/data/make_underking_crypt.rb` |
| Troops | 39–40 | DT: Imp, DT: Spider | `tools/data/make_direnni.rb` |
| Troops | 41–42 | OR: Orc Sergeant, OR: Orc Shaman | `tools/data/make_orsinium.rb` |
| Troops | 43–45 | SB: Zombie, SB: Ghost, SB: Skeletal Warrior | `tools/data/make_scourg_barrow.rb` |
| Troops | 46–47 | LT: Wraith, LT: Ghost | `tools/data/make_lysandus_tomb.rb` |
| Troops | 48–49 | WH: Guard, WH: Lord Woodborne | `tools/data/make_woodborne_hall.rb` |
| Enemies | 68 | Lord Woodborne (`<df_class: Knight>`) | `tools/data/make_woodborne_hall.rb` |
| Troops | 50–52 | CL: Skeletal Warrior, CL: Ghost, CL: Wraith | `tools/data/make_llugwych.rb` |
| Troops | 53 | DT: Guard | `tools/data/make_daggerfall_treasury.rb` |
| Troops | 54–55 | MC: Iron Atronach, MC: Daedra Lord | `tools/data/make_mantellan_crux.rb` |
| Actors | 20–60 | Hireling companions (41, 2–3 per class × race) | `tools/data/make_companions.rb` |
| Actors | 80–82 | Story companions (Edric, Saffir, Vael) | `tools/data/make_companions.rb` |
| Actors | 90–92 | Escortee pool (renamed per escort quest) | `tools/data/make_companions.rb` |
| Enemy | 100 | City Guard (`<df_class: Knight>`, scales to the player) | `tools/data/make_crime.rb` |
| Troop | 56 | CRIME: City Guards (two guards; the Resist fight) | `tools/data/make_crime.rb` |
| Common event | 1 | CRIME: Guard Battle (reserved by `df_arrest` on Resist) | `tools/data/make_crime.rb` |
| Weapons | 1–120 | 12 types × 10 materials (iron 1–12, steel 13–24, silver→daedric 25–120) | `tools/data/make_items.rb` |
| Armors | 1–59 | clothes/robes + helm/cuirass/shields across the material ladder | `tools/data/make_items.rb` |
| Items | 1, 6–10 | Potion of Minor/…/Major Health, Minor/… Magicka, Elixir | `tools/data/make_items.rb` |

The hold's events track their state with self switches (and the key item), so they use no global switches or variables.
Contract switches (401–403) are turned on and off by the quest system (`:switch` in `DF.quest_start`); don't set them in events.
Companions use no global switches or variables: recruited mercs are tracked by party membership, and the one
gated story companion reads switch 21 (main quest active). Inn/city recruit events ("CO: …") hide themselves with self switch A.

Faction mirrors are **read-only** too: use `DF.change_rep(id, n)` and `df_guildmaster(id)`.
Every other faction's rep lives only in the script (`DF.rep(id)` in a conditional branch).

Legal reputation is the "People of <region>" faction's rep: 518 Daggerfall (and Gothway), 523 Sentinel,
526 Wayrest. The crime bounty (gold owed to the law) is a per-region hash on the party (`$game_party.df_crime`),
not a switch or variable. See `src/systems/crime.rb`.

> In the editor, set the database **max** for switches and variables high enough
> (e.g. 600 each) before assigning the upper ranges.
