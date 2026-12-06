# Builds "Woodborne Hall", Lord Woodborne's private estate.  The player
# confronts Woodborne here after Lysandus' ghost names him as the
# murderer (mq_woodborne).  Defeating Woodborne advances the arc to
# :woodborne_dead.  Guards patrol the halls.
# Rerunnable.  Editor must be closed.
#   bash tools/datatool.sh tools/data/make_woodborne_hall.rb

eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")
L = DF::DataTool
MAP_NAME = "Woodborne Hall"

infos = load_data("Data/MapInfos.rvdata2")
map_id = infos.keys.find { |k| infos[k].name == MAP_NAME }
unless map_id
  map_id = infos.keys.max + 1
  info = RPG::MapInfo.new
  info.name = MAP_NAME
  info.order = infos.values.map { |i| i.order }.max + 1
  infos[map_id] = info
end
backup_once(["Data/MapInfos.rvdata2"], "before-woodborne-hall")
save_data(infos, "Data/MapInfos.rvdata2")

troops  = load_data("Data/Troops.rvdata2")
enemies = load_data("Data/Enemies.rvdata2")
items   = load_data("Data/Items.rvdata2")
weapons = load_data("Data/Weapons.rvdata2")
armors  = load_data("Data/Armors.rvdata2")

# Lord Woodborne: a human boss enemy (df_class: Knight, fights at player level)
wb_id = (66...enemies.size).find { |k| enemies[k] && enemies[k].name == "Lord Woodborne" }
unless wb_id
  wb_id = (66...enemies.size).find { |k| enemies[k].nil? || enemies[k].name.empty? }
  wb_id ||= enemies.size
end
wb = enemies[wb_id] || RPG::Enemy.new
wb.name = "Lord Woodborne"
wb.battler_name = "Warrior_m"
wb.battler_hue = 0
wb.params = [1, 0, 0, 0, 0, 0, 0, 0] # overridden by df_class
wb.gold = 500
wb.exp = 200
wb.note = "<df_class: Knight>\n<df_damage: 3-12>"
wb.actions = [RPG::Enemy::Action.new]
wb.actions[0].skill_id = 1  # Attack
wb.drop_items = [RPG::Enemy::DropItem.new, RPG::Enemy::DropItem.new, RPG::Enemy::DropItem.new]
enemies[wb_id] = wb
save_data(enemies, "Data/Enemies.rvdata2")

GUARD_TROOP = solo_troop(troops, enemies, "WH: Guard", "Orc Sergeant")
WOODBORNE_TROOP = solo_troop(troops, enemies, "WH: Lord Woodborne", "Lord Woodborne")
save_data(troops, "Data/Troops.rvdata2")

find_id = lambda { |list, name| (1...list.size).find { |k| list[k] && list[k].name == name } or raise "no #{name}" }
POTION = find_id.call(items, "Potion of Minor Health")

#--- tile ids (tileset 3: Inside) -----------------------------------------------
WOOD_FLOOR  = a5_id(16)
STONE_FLOOR = a5_id(20)
RUG         = 18
TABLE       = 23
IN_WALLS = { :wood => [96, 104, 2], :stone => [80, 88, 2] }
IN_DECOR = {
  "t" => [:auto1, TABLE], "s" => 104, "b" => 209, "c" => 224,
  "m" => [:tall, 80, 88], "h" => [:tall, 65, 73], "j" => [:tall, 64, 72],
  "k" => [:tall, 68, 76], "l" => [:tall, 69, 77], "f" => c_id(85),
  "p" => [:tall, c_id(188), c_id(196)], "d" => c_id(192), "e" => c_id(193),
}

#--- hall map (20 x 13) --------------------------------------------------------
# Woodborne Hall is a noble's manor.  Woodborne (W) is in his study
# at the north end.  Guards (A,B) patrol the corridors.
#
#  W: Lord Woodborne (boss)   A,B: guard enemies
#  H: supply chest   E: exit
PLAN = [
  "####################",    # row 0
  "####################",    # row 1
  "####################",    # row 2
  "#h..k..W.......l.h.#",   # row 3: Woodborne's study
  "#..................#",    # row 4
  "#...f........f.....#",   # row 5
  "#..................#",    # row 6
  "#..ttt.....ttt.....#",   # row 7
  "#..................#",    # row 8
  "#..A........B......#",   # row 9: guards
  "#..................#",    # row 10
  "#..H...............#",   # row 11: supply chest
  "#########E##########",   # row 12: exit
]
MW, MH = 20, [PLAN.size + 1, 14].max
hall = RPG::Map.new(MW, MH)
hall.tileset_id = 3
hall.display_name = "Woodborne Hall"
hall.note = "Built by tools/data/make_woodborne_hall.rb; rerun it instead of editing by hand."
hall.autoplay_bgm = true
hall.bgm = RPG::BGM.new("Dungeon1", 70, 100)
hall.specify_battleback = true
hall.battleback1_name, hall.battleback2_name = "Stone1", "Stone2"

cp = paint_plan(hall, PLAN + [" " * MW] * (MH - PLAN.size),
                :floors => { "." => [WOOD_FLOOR, :wood], "E" => [STONE_FLOOR, :stone] },
                :walls  => { :wood => IN_WALLS[:wood], :stone => IN_WALLS[:stone] },
                :decor  => IN_DECOR, :blank => " ")

# Wall-hung decor
[[4, 2, 166], [10, 2, 162], [15, 2, 160]].each { |x, y, t| hall.data[x, y, 2] = t }

#--- hall events ----------------------------------------------------------------
events = []
add = lambda do |name, letter, opts = {}, &blk|
  x, y = cp[:pos][letter]
  raise "Woodborne Hall: no spot #{letter}" unless x
  e = make_event(events.size + 1, "WH: #{name}", x, y, opts, &blk)
  events << e
  e
end

# Wake-in-temple on defeat
temple_name = "Gothway Temple of Arkay"
temple_id = infos.keys.find { |k| infos[k].name == temple_name } or raise "no map #{temple_name}"
temple = load_data(sprintf("Data/Map%03d.rvdata2", temple_id))
texit = temple.events.values.find { |e| e.name == "GG: Exit" } or raise "temple has no exit"
TX, TY = texit.x, texit.y

# Exit stairs → overworld (patched by make_overworld.rb)
add.call("Exit stairs", "E", :priority => 0, :trigger => 1) do |e|
  e.se("Move", 60)
  e.text("You leave the hall and step out into the", "cool air.")
  e.script("$game_temp.reserve_common_event(0)")
end

# Lord Woodborne — boss confrontation
wb_ev = add.call("Lord Woodborne", "W", :char => "Actor3", :index => 0, :dir => 2) do |e|
  e.if_script("DF::MainQuest.past?(:lysandus_spoken) && !DF::MainQuest.past?(:woodborne_dead)") do
    e.text("Lord Woodborne regards you with suspicion.")
    next
  end
  e.script("df_mq_talk(:woodborne)")
  e.battle(WOODBORNE_TROOP,
    lambda {
      e.text("Lord Woodborne falls to his knees, defeated.")
      e.text("\"You... you cannot prove anything. Lysandus", "was weak. He would have lost the war.\"")
      e.text("\"Do what you will. The kingdom is better", "off for what I did.\"")
      e.script("DF::MainQuest.advance(:woodborne_dead)")
      e.script("DF.quest_done(\"mq_woodborne\", \"Lord Woodborne has been defeated. Lysandus' ghost can rest.\")")
      e.self_switch("A")
    },
    lambda {
      e.recover_all
      e.text("Darkness takes you.")
      e.text("You wake in the Temple of Arkay, battered", "but alive.")
      e.transfer(temple_id, TX, TY - 2, 8, 0)
    },
    lambda { e.route(-1, [[13]], true, true) })
end
add_page(wb_ev, :self_switch => "A", :char => "Actor3", :index => 0, :dir => 2) do |e|
  e.text("The defeated Lord Woodborne slumps against", "the wall, his treachery exposed.")
end

# Guard enemies
enemy = lambda do |name, letter, troop, char, index, wander|
  opts = { :char => char, :index => index, :trigger => 2, :step => false, :move => wander ? 1 : 0 }
  e = make_event(events.size + 1, "WH: #{name}", cp[:pos][letter][0], cp[:pos][letter][1], opts) do |el|
    el.battle(troop,
      lambda { el.self_switch("A") },
      lambda {
        el.recover_all
        el.text("Darkness takes you.")
        el.text("You wake in the Temple of Arkay, battered", "but alive.")
        el.transfer(temple_id, TX, TY - 2, 8, 0)
      },
      lambda { el.route(-1, [[13]], true, true) })
  end
  add_page(e, :self_switch => "A", :priority => 0)
  events << e
  e
end

enemy.call("Guard (west)", "A", GUARD_TROOP, "People4", 6, true)
enemy.call("Guard (east)", "B", GUARD_TROOP, "People4", 7, true)

# Supply chest
chest_ev = add.call("Supply chest", "H",
  :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false) do |el|
  el.se("Chest1")
  el.item(POTION, 3)
  el.gold(200)
  el.text("Three Potions of Minor Health and 200 gold.")
  el.self_switch("A")
end
add_page(chest_ev, :self_switch => "A",
  :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false)

# Save events
hall.events = {}
events.each { |e| hall.events[e.id] = e }

#--- checks ---------------------------------------------------------------------
ex, ey = cp[:pos]["E"]
start = [ex, ey - 1]
fights = events.select { |e| e.pages.any? { |pg| pg.trigger == 2 } }.map { |e| [e.x, e.y] }
problems = check_plan(hall, cp, events, start, fights)
raise "Woodborne Hall checks failed:\n  " + problems.join("\n  ") unless problems.empty?

save_data(hall, sprintf("Data/Map%03d.rvdata2", map_id))
L.log("Woodborne Hall: map #{map_id} #{MW}x#{MH}, #{events.size} events, all reachable")
L.log("enemy: Lord Woodborne (id #{wb_id}), troops: Guard #{GUARD_TROOP}, Woodborne #{WOODBORNE_TROOP}")
