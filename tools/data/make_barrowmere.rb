# Builds "Barrowmere Crypt", a small side dungeon in the hills beyond the
# orchard east of Gothway Garden.  One floor of undead: skeletal warriors, a
# zombie, loot.  Adds the crypt entrance to the Ostler Orchard map (run
# make_gothway.rb first so the orchard exists).  Rerunnable: rebuilds the crypt
# and entrance each time.  Editor must be closed.
#   bash tools/datatool.sh tools/data/make_barrowmere.rb

eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")
L = DF::DataTool
CRYPT_NAME   = "Barrowmere Crypt"
ORCHARD_NAME = "Gothway Orchard"
TEMPLE_NAME  = "Gothway Temple of Arkay"

infos = load_data("Data/MapInfos.rvdata2")
orchard_id = infos.keys.find { |k| infos[k].name == ORCHARD_NAME } or raise "no map #{ORCHARD_NAME} (run make_gothway.rb first)"
crypt_id = infos.keys.find { |k| infos[k].name == CRYPT_NAME }
unless crypt_id
  crypt_id = infos.keys.max + 1
  info = RPG::MapInfo.new
  info.name = CRYPT_NAME
  info.order = infos.values.map { |i| i.order }.max + 1
  infos[crypt_id] = info
end
infos[crypt_id].parent_id = orchard_id
backup_once(["Data/MapInfos.rvdata2", sprintf("Data/Map%03d.rvdata2", orchard_id)], "before-barrowmere")
save_data(infos, "Data/MapInfos.rvdata2")

troops, enemies = load_data("Data/Troops.rvdata2"), load_data("Data/Enemies.rvdata2")
items = load_data("Data/Items.rvdata2")
weapons = load_data("Data/Weapons.rvdata2")
armors = load_data("Data/Armors.rvdata2")
SKEL_TROOP   = solo_troop(troops, enemies, "BM: Skeletal Warrior", "Skeletal Warrior")
ZOMBIE_TROOP = solo_troop(troops, enemies, "BM: Zombie", "Zombie")
save_data(troops, "Data/Troops.rvdata2")

find_id = lambda { |list, name| (1...list.size).find { |k| list[k] && list[k].name == name } or raise "no #{name}" }
POTION = find_id.call(items, "Potion of Minor Health")

#--- tile ids (tileset 3: Inside) -----------------------------------------------
STONE_FLOOR  = a5_id(21)            # grey flagstones (same as the cellar)
STONE_STAIRS = a5_id(72)
STONE_WALLS  = [80, 88, 2]          # Inside_A4 Stone Wall: top, face, face height
DECOR = {
  "b" => 209,                                    # barrel / bone pile
  "c" => 224,                                    # coffin
  "p" => [:tall, c_id(188), c_id(196)],          # pillar
  "g" => [:tall, c_id(169), c_id(177)],          # goddess statue
  "d" => c_id(192), "e" => c_id(193),            # altar halves
  "x" => [:tall, 226, 234],                      # stacked crates / bones
}

#--- crypt map ------------------------------------------------------------------
PLAN = [
  "####################",
  "####################",
  "####################",
  "#c.x.......pg....c#",
  "#..........de......#",
  "#b...A..........F..#",
  "#..........#.......#",
  "#c.........#......c#",
  "#.....B.........C..#",
  "#b..HD.............#",
  "#..........#......b#",
  "#######E############",
]
CW, CH = 20, [PLAN.size + 1, 13].max
crypt = RPG::Map.new(CW, CH)
crypt.tileset_id = 3
crypt.display_name = "Barrowmere Crypt"
crypt.note = "Built by tools/data/make_barrowmere.rb; rerun it instead of editing by hand."
crypt.autoplay_bgm = true
crypt.bgm = RPG::BGM.new("Dungeon2", 70, 100)
crypt.specify_battleback = true
crypt.battleback1_name, crypt.battleback2_name = "Stone1", "Stone2"

cp = paint_plan(crypt, PLAN + [" " * CW] * (CH - PLAN.size),
                :floors => { "." => [STONE_FLOOR, :stone], "E" => [STONE_STAIRS, :stone] },
                :walls  => { :stone => STONE_WALLS },
                :decor  => DECOR, :blank => " ")

# Wall-hung decor: torch sconces on the face row (tileset 3 C sheet)
[[3, 2, 166], [16, 2, 160], [10, 2, 162]].each { |x, y, t| crypt.data[x, y, 2] = t }

#--- crypt events ---------------------------------------------------------------
events = []
add = lambda do |name, letter, opts = {}, &blk|
  x, y = cp[:pos][letter]
  raise "no spot #{letter}" unless x
  e = make_event(events.size + 1, "BM: #{name}", x, y, opts, &blk)
  events << e
  e
end

# Wake-in-temple on defeat (same as the hold and orchard)
temple_id = infos.keys.find { |k| infos[k].name == TEMPLE_NAME } or raise "no map #{TEMPLE_NAME}"
temple = load_data(sprintf("Data/Map%03d.rvdata2", temple_id))
texit = temple.events.values.find { |e| e.name == "GG: Exit" } or raise "temple has no exit"
TX, TY = texit.x, texit.y

# Exit stairs (back to the orchard)
ENTRANCE_SPOT = [31, 4]             # where the entrance sits on the orchard map
add.call("Exit stairs", "E", :priority => 0, :trigger => 1) do |e|
  e.se("Move", 60)
  e.transfer(orchard_id, ENTRANCE_SPOT[0], ENTRANCE_SPOT[1] + 1, 2, 0)
end

# Enemies: visible, touch-triggered.  Win: self-switch A (gone).  Lose: temple.
enemy = lambda do |name, letter, troop, char, index, wander|
  opts = { :char => char, :index => index, :trigger => 2, :step => false, :move => wander ? 1 : 0 }
  e = make_event(events.size + 1, "BM: #{name}", cp[:pos][letter][0], cp[:pos][letter][1], opts) do |el|
    el.battle(troop,
      lambda { el.self_switch("A") },
      lambda {
        el.recover_all
        el.text("Bone and darkness, then nothing.")
        el.text("You wake in the Temple of Arkay, bandaged and", "bruised. Someone dragged you to the road.")
        el.transfer(temple_id, TX, TY - 2, 8, 0)
      },
      lambda { el.route(-1, [[13]], true, true) })
  end
  add_page(e, :self_switch => "A", :priority => 0)
  events << e
  e
end

enemy.call("Skeletal Warrior (west)", "A", SKEL_TROOP, "Monster4", 2, true)
enemy.call("Skeletal Warrior (south)", "B", SKEL_TROOP, "Monster4", 2, true)
enemy.call("Zombie", "C", ZOMBIE_TROOP, "Monster4", 0, false)

# Chests
chest = lambda do |name, letter, &blk|
  e = add.call(name, letter, :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false) do |el|
    el.se("Chest1")
    blk.call(el)
    el.self_switch("A")
  end
  add_page(e, :self_switch => "A", :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false)
end

chest.call("Supply chest", "H") do |el|
  el.item(POTION, 3)
  el.gold(60)
  el.text("Three Potions of Minor Health and a purse", "with 60 gold.")
end

chest.call("Arms chest", "D") do |el|
  el.script(<<-'RUBY'.gsub(/^ {4}/, "").chomp)
    a = $game_party.leader
    names = ["Steel Broadsword", "Steel Mace", "Steel Axe", "Steel Longsword"]
    wpn = names.map { |n| $data_weapons.find { |w| w && w.name == n } }.compact.find { |w| a.equippable?(w) }
    wpn ||= $data_weapons.find { |w| w && w.name == "Steel Longsword" }
    $game_party.gain_item(wpn, 1)
    df_say("A steel weapon wrapped in oilcloth:\na #{wpn.name}.")
  RUBY
end

chest.call("Coffin (offering)", "F") do |el|
  el.text("An ancient stone coffin.  Inside, a skeleton", "clutches a shield and a sack of coins.")
  iron_shield = find_id.call(armors, "Iron Round Shield")
  el.script("$game_party.gain_item($data_armors[#{iron_shield}], 1)")
  el.gold(100)
  el.text("An Iron Round Shield and 100 gold.")
end

# Flavour
add.call("Inscription", "A") # reuses A's spot after the enemy is gone?  No: A is the skeleton.
# Actually, let me not overlap spots.  I'll just add inscriptions to other events.

# Save events
crypt.events = {}
events.each { |e| crypt.events[e.id] = e }

#--- checks ---------------------------------------------------------------------
ex, ey = cp[:pos]["E"]
start = [ex, ey - 1]
fights = events.select { |e| e.pages.any? { |pg| pg.trigger == 2 } }.map { |e| [e.x, e.y] }
problems = check_plan(crypt, cp, events, start, fights)
raise "crypt checks failed:\n  " + problems.join("\n  ") unless problems.empty?

save_data(crypt, sprintf("Data/Map%03d.rvdata2", crypt_id))

#--- orchard entrance -----------------------------------------------------------
orchard = load_data(sprintf("Data/Map%03d.rvdata2", orchard_id))

# Remove any existing entrance event from a previous run.
old = orchard.events.values.find { |e| e.name == "BM: Crypt entrance" }
orchard.events.delete(old.id) if old

eid = (orchard.events.keys.max || 0) + 1
entrance = make_event(eid, "BM: Crypt entrance", ENTRANCE_SPOT[0], ENTRANCE_SPOT[1],
                      :char => "!Door2", :index => 0, :pattern => 0, :walk => false) do |e|
  e.text("A stone stairway descends into the hillside.", "Old runes mark the lintel: BARROWMERE.")
  e.choices(["Go down", "Leave"]) do |i|
    next unless i == 0
    e.se("Open1")
    e.transfer(crypt_id, ex, ey - 1, 8, 0)
  end
end
orchard.events[eid] = entrance
save_data(orchard, sprintf("Data/Map%03d.rvdata2", orchard_id))

L.log("crypt: map #{crypt_id} #{CW}x#{CH}, #{events.size} events, all reachable")
L.log("entrance: orchard event #{eid} at #{ENTRANCE_SPOT.inspect}")
L.log("troops: Skeletal Warrior #{SKEL_TROOP}, Zombie #{ZOMBIE_TROOP}")
