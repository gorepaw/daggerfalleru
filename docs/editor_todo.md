# Editor to-do

Fixes to make by hand in the RPG Maker editor. Tick them off and delete the line when done.

## Database
- [ ] **Armors 8 "Steel Helm" and 9 "Steel Cuirass"**: Equipment Type is Shield and Armor Type is empty.
      Set Steel Helm to Helm / Plate and Steel Cuirass to Body / Plate (they give no armor in combat until then).
- [ ] **Weapon 12 "Iron Battleaxe"** (and 24 "Steel Battleaxe"): both axes get Daggerfall's Battle Axe dice (2–12).
      If the Battleaxe is meant to be the heavier one, add `<df_damage: 2-16>` to its note (Daggerfall's War Axe).
- [ ] **Class 1 "Advisor"** (Eldia's class) has no Daggerfall career, so her skills fall back to Warrior's.
      Either give Eldia one of classes 2–19 or add `<career: Name>` to Advisor's note.
