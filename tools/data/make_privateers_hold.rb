# Builds the starting dungeon, map "Privateer's Hold": the tiles from the ASCII
# plan below and all of its events (intro, chests, enemies, gate, exit). Also
# makes it the new-game start, and adds what it needs to the database: the
# Captain's Key item and troops "PH: Rat", "PH: Giant Bat", "PH: Imp" (found by
# name, so reruns reuse them). Rerunnable: rebuilds the whole map. Editor must be closed.
# Also the targets of the Fighters Guild contract "Smugglers in the Hold"
# (src/content/gothway_contracts.rb): enemies "Smuggler" / "Smuggler Chief",
# troops "PH: Smuggler" / "PH: Smuggler Chief", key item "Smuggler's Ledger".
#   bash tools/datatool.sh tools/data/make_privateers_hold.rb
#
# Route: wake in the wreck cove (intro, name, class pick) -> sea chest (a weapon
# for your best weapon skill) -> grotto (bones with a clue, chest) -> rat cave ->
# cellar hub -> bunkroom past the imp (captain's desk: key, footlocker: armor,
# bed) -> storeroom -> gate -> stair hall -> out to Gothway Garden.

eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")
L = DF::DataTool
MAP_NAME  = "Privateer's Hold"
TOWN_NAME = "Gothway Garden"
TOWN_SPOT = [5, 18, 6]             # inside the west gate, facing east (make_gothway.rb ARRIVAL)
QUEST     = '"ph_escape"'
TEMPLE_NAME = "Gothway Temple of Arkay"   # losing a contract fight: wake there (make_gothway.rb)
SMUGGLERS = ["fg_smugglers", 403]         # contract key and switch (docs/ids.md)

# Legend
#   #  rock / wall (tops and faces are worked out from the floor around them)
#   .  cave floor       ,  hold floor (cobblestones)      ~  sea water
#   b  barrel  c  crate  x  bones  w  wreckage            (decor on the floor)
#   Upper case: events (V W K: smugglers, Fighters Guild contract "fg_smugglers"). Rows are padded with # (or ~ after water).
PLAN = <<'END'.split("\n")
#
#
#
######################,,,,,,,,,,,
#####################,,,,,E,,,,,,,
#####################,b,,,,,,,,,c,
#####################,,,,,,,,,V,,,
######################,,,,,,,,,,,
###########################,
###########################,
###########################G
###########################,
###########################,
######,,,,,,,,,,###########,
#####,,,,,,,,,,,,#########,,,########,,,,,,,,,
#####,cc,,,,B,,b,########,,,,,#######,,,,,,,,,,
#####,F,,,,,,,,M,#######,,,,,,,######,,cc,,H,,,
#####,,,,,,,,,,,,#######,,,,W,,,#####,,,,,,,,,,
######,,,,,,,,,,########,,,,,,,,,,,,,,,,b,,,,,,
##########,,############,,,,,,,,,,,,,,,,,,U,,,,
##########,#############,,,,,,,,,#####,,,,,,,,
##########I#############,,b,,,,,,######,,,,,,
##########,#############,,,,,,,,,
##########,,,,,,,,,,,,,,,,,,T,,,,
########################,,,,,,,,
#########################,,,,,,
###########################.
###########################.
##########################...
##################............
###########.....##...Q.......
##########....D..##..........########....
#########.........##...###....#######..J.
#########..P......#####..................
##########......#######.....R....
###########...#########......
############.##########.....
############.#########.......
#########..........##.........
########....w.......K...w....
#######....b.....S..........~~
######...w.....x.....C....~~~~~
#####~~~~.............~~~~~~~~~~
~~~~~~~~~~~~~...~~~~~~~~~~~~~~~~~~
~
~
END
W, H = 50, PLAN.size

# Dungeon tileset (4): Dungeon_A1/A2/A4/A5/B/C.
CAVE_FLOOR = a5_id(17)             # A5 Ground (Rock Cave)
HOLD_FLOOR = a5_id(33)             # A5 Cobblestones
STAIRS     = a5_id(72)             # A5 Stairs (Stone)
WATER      = 10                    # A1 Water (Rock Cave)
WALLS = { :cave => [81, 89, 1],    # A4 Rock Cave: top kind, face kind, face height
          :hold => [96, 104, 2] }  # A4 Stone
DECOR = { "b" => 238, "c" => 220, "x" => 240, "w" => 109 }   # B: barrel, crate, bones, scrap wood
BED   = [c_id(151), c_id(159)]     # C: straw bed, top and bottom
TABLE = c_id(149)                  # C: table
BONES = 241                        # B: bones (under the drowned sailor)

#--- database: key item and troops ----------------------------------------------
items  = load_data("Data/Items.rvdata2")
troops = load_data("Data/Troops.rvdata2")
enemies = load_data("Data/Enemies.rvdata2")
backup_once(["Data/Items.rvdata2", "Data/Troops.rvdata2", "Data/System.rvdata2",
             "Data/MapInfos.rvdata2", "Data/Map003.rvdata2"], "before-privateers-hold")
backup_once(["Data/Items.rvdata2", "Data/Troops.rvdata2", "Data/Enemies.rvdata2", "Data/Map003.rvdata2"], "before-smugglers")

key_id = db_slot(items, "Captain's Key")
key = items[key_id] || RPG::Item.new
key.id, key.name = key_id, "Captain's Key"
key.icon_index = 242
key.description = "A heavy iron key from the privateer captain's desk."
key.itype_id = 2                   # key item
key.price, key.consumable, key.occasion = 0, false, 3
items[key_id] = key
potion_id = (1...items.size).find { |k| items[k] && items[k].name == "Potion of Minor Health" } or raise "no Potion of Minor Health"

ledger_id = db_slot(items, "Smuggler's Ledger")
ledger = items[ledger_id] || RPG::Item.new
ledger.id, ledger.name = ledger_id, "Smuggler's Ledger"
ledger.icon_index = 229
ledger.description = "A smuggler chief's ledger: cargoes, dates and names."
ledger.itype_id = 2
ledger.price, ledger.consumable, ledger.occasion = 0, false, 3
items[ledger_id] = ledger

# Smugglers are human enemies (<df_class>): they fight at the player's level, with
# that career's HP per level and attributes (combat.rb). One cutlass attack each.
[["Smuggler", "Burglar", "1-6", "Thief_m", 15], ["Smuggler Chief", "Rogue", "2-8", "Warrior_m", 40]].each do |name, career, dmg, battler, gold|
  id = (25...enemies.size).find { |k| enemies[k] && enemies[k].name == name } ||
       (66...enemies.size).find { |k| enemies[k].nil? || enemies[k].name.empty? } || enemies.size
  e = enemies[id] || RPG::Enemy.new
  e.id, e.name = id, name
  e.battler_name, e.battler_hue = battler, 0
  e.params = [20, 0, 50, 50, 40, 40, 50, 50]
  e.exp, e.gold = 0, gold
  e.drop_items = Array.new(3) { RPG::Enemy::DropItem.new }
  a = RPG::Enemy::Action.new
  a.skill_id, a.rating = 1, 5
  e.actions = [a]
  f = RPG::BaseItem::Feature
  e.features = [f.new(22, 0, 0.95), f.new(22, 1, 0.05), f.new(31, 1, 0)]
  e.note = "<df_class: #{career}>
<df_damage: #{dmg}>
Smuggler in Privateer's Hold (make_privateers_hold.rb)."
  enemies[id] = e
end

troop_ids = {}
[["PH: Rat", "Rat"], ["PH: Giant Bat", "Giant Bat"], ["PH: Imp", "Imp"],
 ["PH: Smuggler", "Smuggler"], ["PH: Smuggler Chief", "Smuggler Chief"]].each do |tname, ename|
  troop_ids[ename] = solo_troop(troops, enemies, tname, ename)
end
save_data(enemies, "Data/Enemies.rvdata2")
save_data(items, "Data/Items.rvdata2")
save_data(troops, "Data/Troops.rvdata2")
L.log("items #{key_id} #{key.name}, #{ledger_id} #{ledger.name}; troops #{troop_ids.inspect}")

#--- tiles ------------------------------------------------------------------------
map = RPG::Map.new(W, H)
map.tileset_id = 4
map.display_name = MAP_NAME
map.note = "Starting dungeon. Built by tools/data/make_privateers_hold.rb; rerun it instead of editing by hand."
map.autoplay_bgm = true
map.bgm = RPG::BGM.new("Dungeon1", 90, 100)
map.autoplay_bgs = true
map.bgs = RPG::BGS.new("Drips", 60, 100)
map.specify_battleback = true
map.battleback1_name = "RockCave1"
map.battleback2_name = "RockCave"
raise "plan has #{PLAN.size} rows" unless PLAN.size == H
plan = paint_plan(map, PLAN, :floors => { "." => [CAVE_FLOOR, :cave], "," => [HOLD_FLOOR, :hold], "E" => [STAIRS, :hold] },
                             :water => { "~" => [WATER, :cave] }, :walls => WALLS, :decor => DECOR)
pos = plan[:pos]
bx, by = pos["B"]; map.data[bx, by - 1, 2] = BED[0]; map.data[bx, by, 2] = BED[1]
map.data[pos["M"][0], pos["M"][1], 2] = TABLE
map.data[pos["P"][0], pos["P"][1], 2] = BONES

#--- event helpers ----------------------------------------------------------------
infos = load_data("Data/MapInfos.rvdata2")
hold_id = infos.keys.find { |k| infos[k].name == MAP_NAME }
unless hold_id
  hold_id = infos.keys.max + 1
  info = RPG::MapInfo.new
  info.name = MAP_NAME
  info.order = infos.values.map { |i| i.order }.max + 1
  infos[hold_id] = info
  save_data(infos, "Data/MapInfos.rvdata2")
end
town_id = infos.keys.find { |k| infos[k].name == TOWN_NAME } or raise "no map named #{TOWN_NAME}"
sx, sy = pos["S"]

events = []
add = lambda do |name, letter, opts = {}, &blk|
  raise "no #{letter} in the plan" unless pos[letter]
  x, y = pos[letter]
  e = make_event(events.size + 1, "PH: #{name}", x, y, opts, &blk)
  events << e
  e
end

# Chest: opens once (self switch A). Contents come from the block.
chest = lambda do |name, letter, &contents|
  e = add.call(name, letter, :char => "!Chest", :index => 0, :pattern => 0, :walk => false) do |el|
    el.se("Chest")
    el.route(0, [[17], [15, [3]], [18], [15, [3]], [19], [15, [3]]])
    contents.call(el)
    el.self_switch("A")
  end
  add_page(e, :self_switch => "A", :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false)
end

# Visible enemy: touch it to fight. Win: gone. Run: step back. Lose: wake in the cove.
# warn: [condition script, message lines] shown first with a Fight / Back off choice.
enemy = lambda do |name, letter, troop, char, index, wander, flyer, warn = nil|
  opts = { :char => char, :index => index, :trigger => 2, :step => flyer, :move => wander ? 1 : 0 }
  e = add.call(name, letter, opts) do |el|
    back_off = lambda { el.route(-1, [[13]], true, true) }
    fight = lambda do
      el.battle(troop,
        lambda { el.self_switch("A") },
        lambda {
          el.recover_all
          el.text("Teeth and claws, then nothing...", "You come to on the shingle where you washed up,", "aching all over.")
          el.transfer(hold_id, sx, sy, 8, 0)
        },
        back_off)
    end
    if warn
      el.if_script(warn[0], fight) do
        el.text(*warn[1])
        el.choices(["Fight anyway", "Back off"]) { |i| i == 0 ? fight.call : back_off.call }
      end
    else
      fight.call
    end
  end
  add_page(e, :self_switch => "A", :priority => 0)
end

# Event script: gives and equips the <material> weapon for the leader's best weapon
# skill that their class may use. say: message with %s for the weapon name.
def weapon_script(material, say)
  pairs = [["Longsword", "Long Blade"], ["Shortsword", "Short Blade"], ["Axe", "Axe"],
           ["Mace", "Blunt Weapon"], ["Staff", "Blunt Weapon"], ["Bow", "Archery"], ["Dagger", "Short Blade"]]
  list = pairs.map { |w, sk| ["#{material} #{w}", sk] }.inspect
  <<-'RUBY'.gsub(/^ {4}/, "").chomp.sub("LIST", list).sub("SAY", say.inspect)
    a = $game_party.leader
    best = nil
    LIST.each do |wn, sk|
      w = $data_weapons.find { |x| x && x.name == wn }
      next unless w && a.equippable?(w)
      v = DF.skill(sk, a)
      best = [w, v] if best.nil? || v > best[1]
    end
    if best
      $game_party.gain_item(best[0], 1)
      a.change_equip(0, best[0])
      df_say(sprintf(SAY, best[0].name))
    end
  RUBY
end

#--- events -----------------------------------------------------------------------
intro = add.call("Intro", "S", :priority => 0, :trigger => 3) do |e|
  e.tint(-255, -255, -255, 0, 0, false)
  e.text("Three weeks ago, the Emperor called you to the", "Imperial City.")
  e.text("Two tasks. Put the ghost of King Lysandus to", "rest. And find a letter he sent to the Queen of",
         "Daggerfall — one that never arrived.")
  e.text("He put you on a ship bound for the Iliac Bay.")
  e.se("Thunder3", 70)
  e.text("The storm caught your ship two days from port.", "By nightfall the mast was gone.")
  e.text("Then the hull struck rock, and the sea pulled", "you under.")
  e.text("...You remember your name, at least.")
  e.name_input(1, 16)
  e.text("And what you were trained for.")
  e.script("df_choose_class")
  e.se("Water1", 70)
  e.tint(0, 0, 0, 0, 60)
  e.text("You wake on wet stone, coughing up seawater.",
         "Wreckage drifts in the shallows of a sea cave.", "There's no sign of the crew.")
  e.text("Old steps are cut into the rock above the tide",
         "line. Somebody built a stronghold down here", "once. There has to be a way up.")
  e.script("DF.quest_start(#{QUEST}, \"Privateer's Hold\",\n" \
           "  :text => \"The Emperor sent me to the Iliac Bay, but my ship \" +\n" \
           "    \"sank in a storm. I washed up in a sea cave beneath an old \" +\n" \
           "    \"privateers' stronghold. I need to find a way out.\")")
  e.self_switch("A")
end
add_page(intro, :self_switch => "A", :priority => 0)

chest.call("Sea chest (weapon)", "C") do |e|
  e.text("A sea chest from your ship, wedged in the rocks.")
  e.script(weapon_script("Iron", "Wrapped in oilcloth inside:\nan %s. You take it up."))
  e.item(potion_id, 1)
  e.text("Under it, a Potion of Minor Health.")
end

add.call("Drowned sailor (clue)", "P") do |e|
  e.text("Bones, picked clean and long dead.", "Not one of your crew.")
  e.text("A scrap of oilskin is tucked between the ribs:",
         "\"...Captain went up the stairs and locked the",
         "gate behind him. Key's on his desk in the",
         "bunkroom, past that imp.")
  e.text("Iron won't so much as scratch the little devil.",
         "There's steel in the stores. Me, I'll try the",
         "sea way...\"")
end

chest.call("Grotto chest", "D") do |e|
  e.item(potion_id, 2)
  e.gold(25)
  e.text("Two Potions of Minor Health and a purse", "with 25 gold.")
end

enemy.call("Rat (cove path)", "Q", troop_ids["Rat"], "Monster3", 4, true, false)
enemy.call("Rat (tunnel)", "R", troop_ids["Rat"], "Monster3", 4, true, false)

chest.call("Loose stone", "J") do |e|
  e.gold(15)
  e.text("Behind a loose stone, someone's stash:", "15 gold.")
end

gate = add.call("Gate", "G", :char => "!$Gate1", :index => 0, :pattern => 0, :walk => false) do |e|
  e.if_item(key_id, lambda {
    e.text("A rusted iron gate, locked tight. Beyond it,", "stairs climb toward a breath of fresh air.")
  }) do
    e.text("The captain's key turns with a shriek of rust.")
    e.se("Key")
    e.route(0, [[17], [15, [4]], [18], [15, [4]], [19], [15, [4]]])
    e.item(key_id, -1)
    e.self_switch("A")
  end
end
add_page(gate, :self_switch => "A", :priority => 0, :char => "!$Gate1", :index => 0, :dir => 8, :pattern => 0, :walk => false)

enemy.call("Giant Bat (hub)", "T", troop_ids["Giant Bat"], "Monster3", 0, true, true)
# Imps take no damage from iron (min_metal :steel in df_monsters.rb); steel is in the stores chest.
enemy.call("Imp (bunkroom guard)", "I", troop_ids["Imp"], "Monster1", 3, false, true,
  ["(w = $game_party.leader.weapons).any? && w.all? { |x| DF::Combat.weapon_material(x) < 1 }",
   ["The imp hisses and bares its needle teeth.", "Imps shrug off plain iron. Your weapon won't",
    "so much as scratch it. You'd need steel."]])

desk = add.call("Captain's desk (key)", "M") do |e|
  e.text("A captain's log, swollen with damp.", "The last entry reads:")
  e.text("\"Revenue cutters off the point again. We sail",
         "at high tide and leave the stores to the imp.",
         "Gate key stays here. Nobody comes up the",
         "cave way.\"")
  e.se("Item1")
  e.item(key_id, 1)
  e.text("Under the log lies a heavy iron key.", "You take the Captain's Key.")
  e.self_switch("A")
end
add_page(desk, :self_switch => "A") { |e| e.text("The captain's log. Nothing else of use.") }

chest.call("Footlocker (armor)", "F") do |e|
  e.script(<<-'RUBY'.gsub(/^ {4}/, "").chomp)
    a = $game_party.leader
    got = []
    [["Leather Cuirass", "Apprentice's Robes"], ["Leather Helm", "Apprentice's Hood"]].each do |names|
      arm = names.map { |n| $data_armors.find { |x| x && x.name == n } }.compact.find { |x| a.equippable?(x) }
      next unless arm
      $game_party.gain_item(arm, 1)
      a.change_equip(arm.etype_id, arm) unless a.equips[arm.etype_id]
      got << arm.name
    end
    df_say(got.empty? ? "Moth-eaten rags. Nothing you can use." :
      "A privateer's spare kit:\n" + got.join(" and ") + ".")
  RUBY
end

add.call("Bed (rest)", "B") do |e|
  e.text("A straw pallet. It smells of old sweat,", "but it's dry.")
  e.choices(["Rest 8 hours", "Leave"]) do |i|
    next unless i == 0
    e.script("DF.rest_until((DF.cal.hour + 8) % 24)")
    e.text("You wake stiff but rested. It is \\TIME.")
  end
end

enemy.call("Giant Bat (stores)", "U", troop_ids["Giant Bat"], "Monster3", 0, true, true)

chest.call("Stores chest", "H") do |e|
  e.script(weapon_script("Steel", "A bundle of ship's weapons, greased against\nthe damp. You arm yourself with a %s."))
  e.item(potion_id, 1)
  e.gold(40)
  e.text("Under them, a Potion of Minor Health", "and 40 gold.")
end

add.call("Exit stairs", "E", :priority => 0, :trigger => 1) do |e|
  e.text("Daylight spills down the stairs. Climb out?")
  e.choices(["Climb out", "Not yet"]) do |i|
    next unless i == 0
    e.script("DF.quest_done(#{QUEST}, \"Climbed out of the hold into daylight.\")")
    e.script("DF::MainQuest.advance(:hold_escaped)")
    e.text("You climb into grey daylight and salt wind.", "A walled town stands a short walk inland.")
    e.transfer(town_id, TOWN_SPOT[0], TOWN_SPOT[1], TOWN_SPOT[2], 0)
  end
end

#--- Fighters Guild contract: smugglers (hidden until the contract is taken) --------
temple_id = infos.keys.find { |k| infos[k].name == TEMPLE_NAME } or raise "no map #{TEMPLE_NAME} (run make_gothway.rb first)"
temple = load_data(sprintf("Data/Map%03d.rvdata2", temple_id))
texit = temple.events.values.find { |e| e.name == "GG: Exit" } or raise "temple has no exit"
wake_in_temple = lambda do |el|
  el.recover_all
  el.text("A cudgel across the skull, and the world goes out.")
  el.text("You wake in the Temple of Arkay, bandaged and",
          "sore. Fishermen found you on the shingle and",
          "carried you up the road.")
  el.transfer(temple_id, texit.x, texit.y - 2, 8, 0)
end
smuggler = lambda do |name, letter, troop, char, index, opts = {}|
  raise "no #{letter} in the plan" unless pos[letter]
  x, y = pos[letter]
  e = contract_enemy(events.size + 1, "PH: #{name}", x, y,
                     { :key => SMUGGLERS[0], :switch => SMUGGLERS[1], :troop => troop, :char => char, :index => index,
                       :lose => wake_in_temple }.merge(opts))
  events << e
  e
end
smuggler.call("Smuggler (stair hall)", "V", troop_ids["Smuggler"], "Evil", 0)
smuggler.call("Smuggler (hub)", "W", troop_ids["Smuggler"], "Evil", 0)
smuggler.call("Smuggler Chief (cove)", "K", troop_ids["Smuggler Chief"], "Evil", 1,
  :win => lambda { |el|
    el.se("Item1")
    el.item(ledger_id, 1)
    el.text("The chief drops a fat, oilskin-wrapped book.", "You take the Smuggler's Ledger.")
  })

map.events = {}
events.each { |e| map.events[e.id] = e }

#--- checks: every event reachable from the start --------------------------------
fights = events.select { |e| e.pages[0].trigger == 2 }.map { |e| [e.x, e.y] }
problems = check_plan(map, plan, events, [sx, sy], fights + [pos["G"]], [[bx, by - 1]])
town = load_data(sprintf("Data/Map%03d.rvdata2", town_id))
tflags = load_data("Data/Tilesets.rvdata2")[town.tileset_id].flags
tx, ty = TOWN_SPOT
problems << "#{TOWN_NAME} (#{tx},#{ty}) is not walkable" unless tile_passable?(town, tflags, tx, ty, 0x04)
raise "checks failed:\n  " + problems.join("\n  ") unless problems.empty?

save_data(map, sprintf("Data/Map%03d.rvdata2", hold_id))
sys = load_data("Data/System.rvdata2")
sys.start_map_id, sys.start_x, sys.start_y = hold_id, sx, sy
save_data(sys, "Data/System.rvdata2")
L.log("hold: map #{hold_id} #{W}x#{H}, #{events.size} events, all reachable")
L.log("new game starts at (#{sx},#{sy}); exit leads to #{TOWN_NAME} (map #{town_id}) #{TOWN_SPOT.inspect}")
L.log("backups in backups/*.before-privateers-hold.rvdata2")
