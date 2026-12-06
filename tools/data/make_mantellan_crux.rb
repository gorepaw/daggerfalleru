# Builds "Mantellan Crux", the final dungeon — a pocket realm in Aetherius
# where the Mantella is held.  Nulfaga sends the player here (mq_mantella).
# Touching the Mantella triggers the ending based on who holds the Totem.
# Rerunnable.  Editor must be closed.
#   bash tools/datatool.sh tools/data/make_mantellan_crux.rb

eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")
L = DF::DataTool
MAP_NAME = "Mantellan Crux"

infos = load_data("Data/MapInfos.rvdata2")
map_id = infos.keys.find { |k| infos[k].name == MAP_NAME }
unless map_id
  map_id = infos.keys.max + 1
  info = RPG::MapInfo.new
  info.name = MAP_NAME
  info.order = infos.values.map { |i| i.order }.max + 1
  infos[map_id] = info
end
backup_once(["Data/MapInfos.rvdata2"], "before-mantellan-crux")
save_data(infos, "Data/MapInfos.rvdata2")

troops  = load_data("Data/Troops.rvdata2")
enemies = load_data("Data/Enemies.rvdata2")
items   = load_data("Data/Items.rvdata2")

# Daedric guardians of the Crux
GOLEM_TROOP  = solo_troop(troops, enemies, "MC: Iron Atronach", "Iron Atronach")
DAEDRA_TROOP = solo_troop(troops, enemies, "MC: Daedra Lord", "Daedra Lord")
save_data(troops, "Data/Troops.rvdata2")

find_id = lambda { |list, name| (1...list.size).find { |k| list[k] && list[k].name == name } or raise "no #{name}" }
POTION = find_id.call(items, "Potion of Minor Health")

#--- tile ids (tileset 3: Inside) -----------------------------------------------
STONE_FLOOR  = a5_id(21)
STONE_STAIRS = a5_id(72)
STONE_WALLS  = [80, 88, 2]
DECOR = {
  "p" => [:tall, c_id(188), c_id(196)],
  "g" => [:tall, c_id(169), c_id(177)],
  "d" => c_id(192), "e" => c_id(193),
  "c" => 224,
}

#--- crux map (20 x 15) --------------------------------------------------------
# A surreal pocket realm.  The Mantella (M) floats at the north end
# on a pedestal.  Guardians (A,B,C) protect the approach.
#
#  M: Mantella   A,B,C: guardians   H: supply chest   E: entrance
PLAN = [
  "####################",    # row 0
  "####################",    # row 1
  "####################",    # row 2
  "#p..g..de.M.de..g.p#",   # row 3: Mantella chamber
  "#..................#",    # row 4
  "#p................p#",    # row 5
  "#..................#",    # row 6
  "#...A..........B...#",   # row 7: guardians
  "#..................#",    # row 8
  "#p..g..........g.p.#",   # row 9
  "#..................#",    # row 10
  "#..H.......C.......#",   # row 11: chest, guardian
  "#..................#",    # row 12
  "#########E##########",   # row 13: entrance
]
MW, MH = 20, [PLAN.size + 1, 15].max
crux = RPG::Map.new(MW, MH)
crux.tileset_id = 3
crux.display_name = "Mantellan Crux"
crux.note = "Built by tools/data/make_mantellan_crux.rb; rerun it instead of editing by hand."
crux.autoplay_bgm = true
crux.bgm = RPG::BGM.new("Dungeon3", 70, 100)
crux.specify_battleback = true
crux.battleback1_name, crux.battleback2_name = "DemonCastle1", "DemonCastle2"

cp = paint_plan(crux, PLAN + [" " * MW] * (MH - PLAN.size),
                :floors => { "." => [STONE_FLOOR, :stone], "E" => [STONE_STAIRS, :stone] },
                :walls  => { :stone => STONE_WALLS },
                :decor  => DECOR, :blank => " ")

# Wall-hung decor
[[4, 2, 166], [10, 2, 162], [15, 2, 160]].each { |x, y, t| crux.data[x, y, 2] = t }

#--- crux events ----------------------------------------------------------------
events = []
add = lambda do |name, letter, opts = {}, &blk|
  x, y = cp[:pos][letter]
  raise "Mantellan Crux: no spot #{letter}" unless x
  e = make_event(events.size + 1, "MC: #{name}", x, y, opts, &blk)
  events << e
  e
end

# Wake-in-temple on defeat
temple_name = "Gothway Temple of Arkay"
temple_id = infos.keys.find { |k| infos[k].name == temple_name } or raise "no map #{temple_name}"
temple = load_data(sprintf("Data/Map%03d.rvdata2", temple_id))
texit = temple.events.values.find { |e| e.name == "GG: Exit" } or raise "temple has no exit"
TX, TY = texit.x, texit.y

# Entrance (exit back to overworld — patched by make_overworld.rb)
add.call("Exit stairs", "E", :priority => 0, :trigger => 1) do |e|
  e.se("Move", 60)
  e.text("You feel reality shift around you as you", "step back from the Crux.")
  e.script("$game_temp.reserve_common_event(0)")
end

# The Mantella — the final quest objective
mantella = add.call("Mantella", "M",
  :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false) do |e|
  e.if_script("DF.quest_active?(\"mq_mantella\")", lambda {
    e.text("A glowing orb pulses with power beyond", "mortal comprehension. This is the Mantella,")
    e.text("the heart of Numidium.", "")
  }) do
    e.text("You reach out and touch the Mantella.", "A surge of power courses through you.")
    e.script("DF::MainQuest.advance(:mantella_freed)")
    e.script("DF.quest_done(\"mq_mantella\", \"I touched the Mantella. The power of Numidium is unleashed.\")")
    e.script("df_mq_ending")
  end
end

# Guardian enemies: visible, touch-triggered
enemy = lambda do |name, letter, troop, char, index, wander|
  opts = { :char => char, :index => index, :trigger => 2, :step => false, :move => wander ? 1 : 0 }
  e = make_event(events.size + 1, "MC: #{name}", cp[:pos][letter][0], cp[:pos][letter][1], opts) do |el|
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

enemy.call("Iron Atronach (NW)", "A", GOLEM_TROOP, "Monster3", 6, false)
enemy.call("Daedra Lord (NE)", "B", DAEDRA_TROOP, "Monster3", 4, true)
enemy.call("Iron Atronach (S)", "C", GOLEM_TROOP, "Monster3", 6, false)

# Supply chest
chest_ev = add.call("Supply chest", "H",
  :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false) do |el|
  el.se("Chest1")
  el.item(POTION, 5)
  el.gold(500)
  el.text("Five Potions of Minor Health and 500 gold.")
  el.self_switch("A")
end
add_page(chest_ev, :self_switch => "A",
  :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false)

# Save events
crux.events = {}
events.each { |e| crux.events[e.id] = e }

#--- checks ---------------------------------------------------------------------
ex, ey = cp[:pos]["E"]
start = [ex, ey - 1]
fights = events.select { |e| e.pages.any? { |pg| pg.trigger == 2 } }.map { |e| [e.x, e.y] }
problems = check_plan(crux, cp, events, start, fights)
raise "Mantellan Crux checks failed:\n  " + problems.join("\n  ") unless problems.empty?

save_data(crux, sprintf("Data/Map%03d.rvdata2", map_id))
L.log("Mantellan Crux: map #{map_id} #{MW}x#{MH}, #{events.size} events, all reachable")
L.log("troops: Iron Atronach #{GOLEM_TROOP}, Daedra Lord #{DAEDRA_TROOP}")
