# Builds "Scourg Barrow", the Necromancers' crypt in the Dragontail
# Mountains.  Morgiah sends the player here to deliver a letter
# (mq_morgiah).  Mannimarco, King of Worms, resides in the inner
# sanctum for the Act 3 totem quest.
# Rerunnable.  Editor must be closed.
#   bash tools/datatool.sh tools/data/make_scourg_barrow.rb

eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")
L = DF::DataTool
MAP_NAME = "Scourg Barrow"

infos = load_data("Data/MapInfos.rvdata2")
map_id = infos.keys.find { |k| infos[k].name == MAP_NAME }
unless map_id
  map_id = infos.keys.max + 1
  info = RPG::MapInfo.new
  info.name = MAP_NAME
  info.order = infos.values.map { |i| i.order }.max + 1
  infos[map_id] = info
end
backup_once(["Data/MapInfos.rvdata2"], "before-scourg-barrow")
save_data(infos, "Data/MapInfos.rvdata2")

troops  = load_data("Data/Troops.rvdata2")
enemies = load_data("Data/Enemies.rvdata2")
items   = load_data("Data/Items.rvdata2")
weapons = load_data("Data/Weapons.rvdata2")
armors  = load_data("Data/Armors.rvdata2")

ZOMBIE_TROOP = solo_troop(troops, enemies, "SB: Zombie", "Zombie")
GHOST_TROOP  = solo_troop(troops, enemies, "SB: Ghost", "Ghost")
SKEL_TROOP   = solo_troop(troops, enemies, "SB: Skeletal Warrior", "Skeletal Warrior")
save_data(troops, "Data/Troops.rvdata2")

find_id = lambda { |list, name| (1...list.size).find { |k| list[k] && list[k].name == name } or raise "no #{name}" }
POTION = find_id.call(items, "Potion of Minor Health")

#--- tile ids (tileset 3: Inside) -----------------------------------------------
STONE_FLOOR  = a5_id(21)
STONE_STAIRS = a5_id(72)
STONE_WALLS  = [80, 88, 2]
DECOR = {
  "b" => 209,                                    # barrel / bone pile
  "c" => 224,                                    # coffin
  "p" => [:tall, c_id(188), c_id(196)],          # pillar
  "g" => [:tall, c_id(169), c_id(177)],          # goddess statue
  "d" => c_id(192), "e" => c_id(193),            # altar halves
  "x" => [:tall, 226, 234],                      # stacked crates / bones
}

#--- crypt map (25 x 18) -------------------------------------------------------
# The barrow is a Necromancers' crypt.  Mannimarco holds court in the
# north chamber.  A necromancer agent (N) in the mid-hall accepts
# Morgiah's letter.  Undead patrol the passages.
#
#  M: Mannimarco     N: Necromancer agent (letter delivery)
#  A,B,C,D: enemy spots   H: supply chest   J: loot chest
#  E: exit
PLAN = [
  "#########################",    # row 0
  "#########################",    # row 1
  "#########################",    # row 2
  "#p...c.de..M..de.c...p.#",    # row 3: Mannimarco's sanctum
  "#.......................#",    # row 4
  "#p...........g.......p.#",    # row 5
  "#.......................#",    # row 6
  "#...A.............B.....#",    # row 7: enemies
  "#.......................#",    # row 8
  "######...#####...#######",    # row 9: dividing wall
  "#.......................#",    # row 10
  "#..H.......N.......J...#",    # row 11: chests, necromancer
  "#.......................#",    # row 12
  "#...C.............D.....#",    # row 13: enemies
  "#.......................#",    # row 14
  "#c.p.............p.c...#",    # row 15
  "############E############",   # row 16: exit
]
MW, MH = 25, [PLAN.size + 1, 18].max
barrow = RPG::Map.new(MW, MH)
barrow.tileset_id = 3
barrow.display_name = "Scourg Barrow"
barrow.note = "Built by tools/data/make_scourg_barrow.rb; rerun it instead of editing by hand."
barrow.autoplay_bgm = true
barrow.bgm = RPG::BGM.new("Dungeon2", 70, 100)
barrow.specify_battleback = true
barrow.battleback1_name, barrow.battleback2_name = "Stone1", "Stone2"

cp = paint_plan(barrow, PLAN + [" " * MW] * (MH - PLAN.size),
                :floors => { "." => [STONE_FLOOR, :stone], "E" => [STONE_STAIRS, :stone] },
                :walls  => { :stone => STONE_WALLS },
                :decor  => DECOR, :blank => " ")

# Wall-hung decor: torch sconces
[[4, 2, 166], [12, 2, 162], [20, 2, 160]].each { |x, y, t| barrow.data[x, y, 2] = t }

#--- barrow events --------------------------------------------------------------
events = []
add = lambda do |name, letter, opts = {}, &blk|
  x, y = cp[:pos][letter]
  raise "Scourg Barrow: no spot #{letter}" unless x
  e = make_event(events.size + 1, "SB: #{name}", x, y, opts, &blk)
  events << e
  e
end

# Wake-in-temple on defeat: Gothway Temple of Arkay
temple_name = "Gothway Temple of Arkay"
temple_id = infos.keys.find { |k| infos[k].name == temple_name } or raise "no map #{temple_name}"
temple = load_data(sprintf("Data/Map%03d.rvdata2", temple_id))
texit = temple.events.values.find { |e| e.name == "GG: Exit" } or raise "temple has no exit"
TX, TY = texit.x, texit.y

# Exit stairs → overworld (patched by make_overworld.rb)
add.call("Exit stairs", "E", :priority => 0, :trigger => 1) do |e|
  e.se("Move", 60)
  e.text("You climb the crumbling stairs and emerge", "into the mountain air.")
  e.script("$game_temp.reserve_common_event(0)")
end

# Mannimarco — King of Worms
add.call("Mannimarco", "M", :char => "Actor3", :index => 4, :dir => 2) do |e|
  e.script("df_mq_talk(:mannimarco)")
end

# Necromancer agent — delivers Morgiah's letter
add.call("Necromancer", "N", :char => "People5", :index => 0, :dir => 2) do |e|
  e.if_script("DF.quest_active?(\"mq_morgiah\") && DF.quest_stage(\"mq_morgiah\") == 0", lambda {
    e.text("A hooded figure eyes you with contempt.", "\"State your business, mortal.\"")
  }) do
    e.text("You present Princess Morgiah's letter.", "The necromancer reads it carefully.")
    e.text("\"Interesting. The princess offers much in", "exchange for our patronage. Tell her we")
    e.text("accept her terms. She shall have what she", "desires.\"")
    e.script("DF.quest_set_stage(\"mq_morgiah\", 1)")
    e.script("DF.quest_note(\"mq_morgiah\", \"The Necromancers accepted Morgiah's proposal. I should return to her with the news.\")")
  end
end

# Enemies: visible, touch-triggered
enemy = lambda do |name, letter, troop, char, index, wander|
  opts = { :char => char, :index => index, :trigger => 2, :step => false, :move => wander ? 1 : 0 }
  e = make_event(events.size + 1, "SB: #{name}", cp[:pos][letter][0], cp[:pos][letter][1], opts) do |el|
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

enemy.call("Zombie (NW)", "A", ZOMBIE_TROOP, "Monster3", 0, false)
enemy.call("Ghost (NE)", "B", GHOST_TROOP, "Monster3", 4, true)
enemy.call("Skeletal Warrior (SW)", "C", SKEL_TROOP, "Monster3", 2, true)
enemy.call("Zombie (SE)", "D", ZOMBIE_TROOP, "Monster3", 0, false)

# Supply chest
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
  el.gold(120)
  el.text("Three Potions of Minor Health and 120 gold.")
end

chest.call("Loot chest", "J") do |el|
  el.item(POTION, 2)
  el.gold(200)
  el.text("Two Potions of Minor Health and 200 gold.")
end

# Save events
barrow.events = {}
events.each { |e| barrow.events[e.id] = e }

#--- checks ---------------------------------------------------------------------
ex, ey = cp[:pos]["E"]
start = [ex, ey - 1]
fights = events.select { |e| e.pages.any? { |pg| pg.trigger == 2 } }.map { |e| [e.x, e.y] }
problems = check_plan(barrow, cp, events, start, fights)
raise "Scourg Barrow checks failed:\n  " + problems.join("\n  ") unless problems.empty?

save_data(barrow, sprintf("Data/Map%03d.rvdata2", map_id))
L.log("Scourg Barrow: map #{map_id} #{MW}x#{MH}, #{events.size} events, all reachable")
L.log("troops: Zombie #{ZOMBIE_TROOP}, Ghost #{GHOST_TROOP}, Skeletal Warrior #{SKEL_TROOP}")
