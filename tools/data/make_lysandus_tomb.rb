# Builds "Lysandus' Tomb", the hidden true resting place of King
# Lysandus.  The player uses the Dust of Restful Death here (mq_tomb)
# to speak with Lysandus' ghost, learning that Woodborne murdered him.
# A small undead-filled crypt.
# Rerunnable.  Editor must be closed.
#   bash tools/datatool.sh tools/data/make_lysandus_tomb.rb

eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")
L = DF::DataTool
MAP_NAME = "Lysandus' Tomb"

infos = load_data("Data/MapInfos.rvdata2")
map_id = infos.keys.find { |k| infos[k].name == MAP_NAME }
unless map_id
  map_id = infos.keys.max + 1
  info = RPG::MapInfo.new
  info.name = MAP_NAME
  info.order = infos.values.map { |i| i.order }.max + 1
  infos[map_id] = info
end
backup_once(["Data/MapInfos.rvdata2"], "before-lysandus-tomb")
save_data(infos, "Data/MapInfos.rvdata2")

troops  = load_data("Data/Troops.rvdata2")
enemies = load_data("Data/Enemies.rvdata2")
items   = load_data("Data/Items.rvdata2")

WRAITH_TROOP = solo_troop(troops, enemies, "LT: Wraith", "Wraith")
GHOST_TROOP  = solo_troop(troops, enemies, "LT: Ghost", "Ghost")
save_data(troops, "Data/Troops.rvdata2")

find_id = lambda { |list, name| (1...list.size).find { |k| list[k] && list[k].name == name } or raise "no #{name}" }
POTION = find_id.call(items, "Potion of Minor Health")

#--- tile ids (tileset 3: Inside) -----------------------------------------------
STONE_FLOOR  = a5_id(21)
STONE_STAIRS = a5_id(72)
STONE_WALLS  = [80, 88, 2]
DECOR = {
  "b" => 209,
  "c" => 224,                                    # coffin
  "p" => [:tall, c_id(188), c_id(196)],          # pillar
  "g" => [:tall, c_id(169), c_id(177)],          # goddess statue
  "d" => c_id(192), "e" => c_id(193),            # altar halves
}

#--- tomb map (20 x 14) --------------------------------------------------------
# A hidden crypt beneath the battlefield of Cryngaine.  Lysandus was
# secretly buried here.  His sarcophagus (L) is the quest objective.
#
#  L: Lysandus' sarcophagus   A,B: enemy spots   H: supply chest
#  E: exit
PLAN = [
  "####################",    # row 0
  "####################",    # row 1
  "####################",    # row 2
  "#p.c..de..L..c...p.#",   # row 3: sarcophagus
  "#..................#",    # row 4
  "#p..g.........g..p.#",   # row 5
  "#..................#",    # row 6
  "#...A..........B...#",   # row 7: enemies
  "#..................#",    # row 8
  "#c.p..........p..c.#",   # row 9
  "#..................#",    # row 10
  "#..H...............#",   # row 11: supply chest
  "#########E##########",   # row 12: exit
]
MW, MH = 20, [PLAN.size + 1, 14].max
tomb = RPG::Map.new(MW, MH)
tomb.tileset_id = 3
tomb.display_name = "Lysandus' Tomb"
tomb.note = "Built by tools/data/make_lysandus_tomb.rb; rerun it instead of editing by hand."
tomb.autoplay_bgm = true
tomb.bgm = RPG::BGM.new("Dungeon2", 60, 100)
tomb.specify_battleback = true
tomb.battleback1_name, tomb.battleback2_name = "Stone1", "Stone2"

cp = paint_plan(tomb, PLAN + [" " * MW] * (MH - PLAN.size),
                :floors => { "." => [STONE_FLOOR, :stone], "E" => [STONE_STAIRS, :stone] },
                :walls  => { :stone => STONE_WALLS },
                :decor  => DECOR, :blank => " ")

# Wall-hung decor
[[4, 2, 166], [10, 2, 162], [15, 2, 160]].each { |x, y, t| tomb.data[x, y, 2] = t }

#--- tomb events ----------------------------------------------------------------
events = []
add = lambda do |name, letter, opts = {}, &blk|
  x, y = cp[:pos][letter]
  raise "Lysandus' Tomb: no spot #{letter}" unless x
  e = make_event(events.size + 1, "LT: #{name}", x, y, opts, &blk)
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
  e.text("You climb the stairs and emerge from the", "hidden crypt.")
  e.script("$game_temp.reserve_common_event(0)")
end

# Lysandus' sarcophagus — the quest objective
lysa = add.call("Lysandus' sarcophagus", "L",
  :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false) do |e|
  e.if_script("DF.quest_active?(\"mq_tomb\")", lambda {
    e.text("An ancient stone sarcophagus. The lid is", "sealed with iron bands.")
  }) do
    e.text("You sprinkle the Dust of Restful Death upon", "the sarcophagus. The air grows cold.")
    e.script("df_mq_talk(:lysandus)")
    e.self_switch("A")
  end
end
add_page(lysa, :self_switch => "A",
  :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false) do |e|
  e.text("The sarcophagus of King Lysandus.", "His ghost has spoken.")
end

# Enemies: visible, touch-triggered
enemy = lambda do |name, letter, troop, char, index, wander|
  opts = { :char => char, :index => index, :trigger => 2, :step => false, :move => wander ? 1 : 0 }
  e = make_event(events.size + 1, "LT: #{name}", cp[:pos][letter][0], cp[:pos][letter][1], opts) do |el|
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

enemy.call("Wraith", "A", WRAITH_TROOP, "Monster3", 4, true)
enemy.call("Ghost", "B", GHOST_TROOP, "Monster3", 4, true)

# Supply chest
chest_ev = add.call("Supply chest", "H",
  :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false) do |el|
  el.se("Chest1")
  el.item(POTION, 3)
  el.gold(100)
  el.text("Three Potions of Minor Health and 100 gold.")
  el.self_switch("A")
end
add_page(chest_ev, :self_switch => "A",
  :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false)

# Save events
tomb.events = {}
events.each { |e| tomb.events[e.id] = e }

#--- checks ---------------------------------------------------------------------
ex, ey = cp[:pos]["E"]
start = [ex, ey - 1]
fights = events.select { |e| e.pages.any? { |pg| pg.trigger == 2 } }.map { |e| [e.x, e.y] }
problems = check_plan(tomb, cp, events, start, fights)
raise "Lysandus' Tomb checks failed:\n  " + problems.join("\n  ") unless problems.empty?

save_data(tomb, sprintf("Data/Map%03d.rvdata2", map_id))
L.log("Lysandus' Tomb: map #{map_id} #{MW}x#{MH}, #{events.size} events, all reachable")
L.log("troops: Wraith #{WRAITH_TROOP}, Ghost #{GHOST_TROOP}")
