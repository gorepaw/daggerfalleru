# Builds "Castle Llugwych", a ruined castle dungeon where the Necromancers
# have hidden a cursed relic.  The player retrieves it for the Underking's
# agent (mq_underking).  The relic chest sets quest stage to 1.
# Rerunnable.  Editor must be closed.
#   bash tools/datatool.sh tools/data/make_llugwych.rb

eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")
L = DF::DataTool
MAP_NAME = "Castle Llugwych"

infos = load_data("Data/MapInfos.rvdata2")
map_id = infos.keys.find { |k| infos[k].name == MAP_NAME }
unless map_id
  map_id = infos.keys.max + 1
  info = RPG::MapInfo.new
  info.name = MAP_NAME
  info.order = infos.values.map { |i| i.order }.max + 1
  infos[map_id] = info
end
backup_once(["Data/MapInfos.rvdata2"], "before-llugwych")
save_data(infos, "Data/MapInfos.rvdata2")

troops  = load_data("Data/Troops.rvdata2")
enemies = load_data("Data/Enemies.rvdata2")
items   = load_data("Data/Items.rvdata2")

SKEL_TROOP  = solo_troop(troops, enemies, "CL: Skeletal Warrior", "Skeletal Warrior")
GHOST_TROOP = solo_troop(troops, enemies, "CL: Ghost", "Ghost")
WRAITH_TROOP = solo_troop(troops, enemies, "CL: Wraith", "Wraith")
save_data(troops, "Data/Troops.rvdata2")

find_id = lambda { |list, name| (1...list.size).find { |k| list[k] && list[k].name == name } or raise "no #{name}" }
POTION = find_id.call(items, "Potion of Minor Health")

#--- tile ids (tileset 3: Inside) -----------------------------------------------
STONE_FLOOR  = a5_id(21)
STONE_STAIRS = a5_id(72)
STONE_WALLS  = [80, 88, 2]
DECOR = {
  "b" => 209,
  "c" => 224,
  "p" => [:tall, c_id(188), c_id(196)],
  "g" => [:tall, c_id(169), c_id(177)],
  "d" => c_id(192), "e" => c_id(193),
  "x" => [:tall, 226, 234],
}

#--- castle map (25 x 18) -------------------------------------------------------
# A ruined castle infested with undead.  The cursed relic (R) is in the
# inner chamber.  Undead patrol the halls.
#
#  R: cursed relic chest   A,B,C,D: enemy spots   H: supply chest
#  E: exit
PLAN = [
  "#########################",    # row 0
  "#########################",    # row 1
  "#########################",    # row 2
  "#p...g..de..R..de.g...p.#",   # row 3: inner sanctum, relic
  "#.......................#",    # row 4
  "#p..........x........p.#",    # row 5
  "#.......................#",    # row 6
  "#...A.............B.....#",   # row 7: enemies
  "#.......................#",    # row 8
  "######...#####...#######",    # row 9: dividing wall
  "#.......................#",    # row 10
  "#..H.................x..#",   # row 11: supply chest
  "#.......................#",    # row 12
  "#...C.............D.....#",   # row 13: enemies
  "#.......................#",    # row 14
  "#c.p.............p.c...#",    # row 15
  "############E############",   # row 16: exit
]
MW, MH = 25, [PLAN.size + 1, 18].max
castle = RPG::Map.new(MW, MH)
castle.tileset_id = 3
castle.display_name = "Castle Llugwych"
castle.note = "Built by tools/data/make_llugwych.rb; rerun it instead of editing by hand."
castle.autoplay_bgm = true
castle.bgm = RPG::BGM.new("Dungeon2", 60, 100)
castle.specify_battleback = true
castle.battleback1_name, castle.battleback2_name = "Stone1", "Stone2"

cp = paint_plan(castle, PLAN + [" " * MW] * (MH - PLAN.size),
                :floors => { "." => [STONE_FLOOR, :stone], "E" => [STONE_STAIRS, :stone] },
                :walls  => { :stone => STONE_WALLS },
                :decor  => DECOR, :blank => " ")

# Wall-hung decor: torch sconces
[[4, 2, 166], [12, 2, 162], [20, 2, 160]].each { |x, y, t| castle.data[x, y, 2] = t }

#--- castle events --------------------------------------------------------------
events = []
add = lambda do |name, letter, opts = {}, &blk|
  x, y = cp[:pos][letter]
  raise "Castle Llugwych: no spot #{letter}" unless x
  e = make_event(events.size + 1, "CL: #{name}", x, y, opts, &blk)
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
  e.text("You pick your way through the crumbling", "castle and emerge outside.")
  e.script("$game_temp.reserve_common_event(0)")
end

# Cursed relic chest — the mq_underking quest objective
relic = add.call("Cursed relic", "R",
  :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false) do |e|
  e.if_script("DF.quest_active?(\"mq_underking\") && DF.quest_stage(\"mq_underking\") == 0", lambda {
    e.text("A heavy chest bound in dark iron.", "It radiates a foul enchantment.")
  }) do
    e.se("Chest1")
    e.text("You open the chest and find the cursed", "relic — a black soul gem pulsing with")
    e.text("dark energy. It burns cold in your hands,", "but you wrap it carefully.")
    e.script("DF.quest_set_stage(\"mq_underking\", 1)")
    e.script("DF.quest_note(\"mq_underking\", \"I found the cursed relic in Castle Llugwych. I should return it to the Underking's agent.\")")
    e.self_switch("A")
  end
end
add_page(relic, :self_switch => "A",
  :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false) do |e|
  e.text("The chest is empty. You already took the", "cursed relic.")
end

# Enemies: visible, touch-triggered
enemy = lambda do |name, letter, troop, char, index, wander|
  opts = { :char => char, :index => index, :trigger => 2, :step => false, :move => wander ? 1 : 0 }
  e = make_event(events.size + 1, "CL: #{name}", cp[:pos][letter][0], cp[:pos][letter][1], opts) do |el|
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

enemy.call("Skeletal Warrior (NW)", "A", SKEL_TROOP, "Monster3", 2, true)
enemy.call("Ghost (NE)", "B", GHOST_TROOP, "Monster3", 4, true)
enemy.call("Wraith (SW)", "C", WRAITH_TROOP, "Monster3", 4, false)
enemy.call("Skeletal Warrior (SE)", "D", SKEL_TROOP, "Monster3", 2, true)

# Supply chest
chest_ev = add.call("Supply chest", "H",
  :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false) do |el|
  el.se("Chest1")
  el.item(POTION, 3)
  el.gold(150)
  el.text("Three Potions of Minor Health and 150 gold.")
  el.self_switch("A")
end
add_page(chest_ev, :self_switch => "A",
  :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false)

# Save events
castle.events = {}
events.each { |e| castle.events[e.id] = e }

#--- checks ---------------------------------------------------------------------
ex, ey = cp[:pos]["E"]
start = [ex, ey - 1]
fights = events.select { |e| e.pages.any? { |pg| pg.trigger == 2 } }.map { |e| [e.x, e.y] }
problems = check_plan(castle, cp, events, start, fights)
raise "Castle Llugwych checks failed:\n  " + problems.join("\n  ") unless problems.empty?

save_data(castle, sprintf("Data/Map%03d.rvdata2", map_id))
L.log("Castle Llugwych: map #{map_id} #{MW}x#{MH}, #{events.size} events, all reachable")
L.log("troops: Skeletal Warrior #{SKEL_TROOP}, Ghost #{GHOST_TROOP}, Wraith #{WRAITH_TROOP}")
