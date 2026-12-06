# Builds "Direnni Tower", a small dungeon on the Isle of Balfiera where
# Medora Direnni is trapped.  The player needs the unicorn horn from
# Nulfaga (Shedungent) to complete mq_medora.  Enemies guard the
# crumbling halls.
# Rerunnable.  Editor must be closed.
#   bash tools/datatool.sh tools/data/make_direnni.rb

eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")
L = DF::DataTool
MAP_NAME = "Direnni Tower"

infos = load_data("Data/MapInfos.rvdata2")
map_id = infos.keys.find { |k| infos[k].name == MAP_NAME }
unless map_id
  map_id = infos.keys.max + 1
  info = RPG::MapInfo.new
  info.name = MAP_NAME
  info.order = infos.values.map { |i| i.order }.max + 1
  infos[map_id] = info
end
backup_once(["Data/MapInfos.rvdata2"], "before-direnni")
save_data(infos, "Data/MapInfos.rvdata2")

troops  = load_data("Data/Troops.rvdata2")
enemies = load_data("Data/Enemies.rvdata2")
items   = load_data("Data/Items.rvdata2")
weapons = load_data("Data/Weapons.rvdata2")
armors  = load_data("Data/Armors.rvdata2")

IMP_TROOP    = solo_troop(troops, enemies, "DT: Imp", "Imp")
SPIDER_TROOP = solo_troop(troops, enemies, "DT: Spider", "Spider")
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

#--- tower map (20 x 15) -------------------------------------------------------
# A crumbling tower on the Isle of Balfiera.  Medora Direnni is trapped
# in the upper chamber by a curse.  Enemies (imps, spiders) have
# overrun the lower halls.
#
#  A,B: enemy spots   H: supply chest   M: Medora   E: exit
PLAN = [
  "####################",    # row 0
  "####################",    # row 1
  "####################",    # row 2
  "#p.....de......p...#",    # row 3
  "#..................#",    # row 4
  "#.....M............#",    # row 5: Medora
  "#..................#",    # row 6
  "#p.........p.......#",    # row 7
  "#......#...........#",    # row 8
  "#..A...#.......B...#",    # row 9: enemies
  "#......#...........#",    # row 10
  "#......#.....H.....#",    # row 11: supply chest
  "#......#...........#",    # row 12
  "#########E##########",    # row 13: exit
]
MW, MH = 20, [PLAN.size + 1, 15].max
tower = RPG::Map.new(MW, MH)
tower.tileset_id = 3
tower.display_name = "Direnni Tower"
tower.note = "Built by tools/data/make_direnni.rb; rerun it instead of editing by hand."
tower.autoplay_bgm = true
tower.bgm = RPG::BGM.new("Dungeon1", 70, 100)
tower.specify_battleback = true
tower.battleback1_name, tower.battleback2_name = "Stone1", "Stone2"

cp = paint_plan(tower, PLAN + [" " * MW] * (MH - PLAN.size),
                :floors => { "." => [STONE_FLOOR, :stone], "E" => [STONE_STAIRS, :stone] },
                :walls  => { :stone => STONE_WALLS },
                :decor  => DECOR, :blank => " ")

# Wall-hung decor: torch sconces
[[4, 2, 166], [10, 2, 162], [15, 2, 160]].each { |x, y, t| tower.data[x, y, 2] = t }

#--- tower events ---------------------------------------------------------------
events = []
add = lambda do |name, letter, opts = {}, &blk|
  x, y = cp[:pos][letter]
  raise "Direnni Tower: no spot #{letter}" unless x
  e = make_event(events.size + 1, "DT: #{name}", x, y, opts, &blk)
  events << e
  e
end

# Wake-in-temple on defeat: Gothway Temple of Arkay (nearest temple)
temple_name = "Gothway Temple of Arkay"
temple_id = infos.keys.find { |k| infos[k].name == temple_name } or raise "no map #{temple_name}"
temple = load_data(sprintf("Data/Map%03d.rvdata2", temple_id))
texit = temple.events.values.find { |e| e.name == "GG: Exit" } or raise "temple has no exit"
TX, TY = texit.x, texit.y

# Exit stairs → overworld (patched by make_overworld.rb)
add.call("Exit stairs", "E", :priority => 0, :trigger => 1) do |e|
  e.se("Move", 60)
  e.text("You descend the crumbling tower stairs and", "emerge onto the rocky shore.")
  e.script("$game_temp.reserve_common_event(0)")
end

# Enemies: visible, touch-triggered
enemy = lambda do |name, letter, troop, char, index, wander|
  opts = { :char => char, :index => index, :trigger => 2, :step => false, :move => wander ? 1 : 0 }
  e = make_event(events.size + 1, "DT: #{name}", cp[:pos][letter][0], cp[:pos][letter][1], opts) do |el|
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

enemy.call("Imp", "A", IMP_TROOP, "Monster3", 4, true)
enemy.call("Spider", "B", SPIDER_TROOP, "Monster3", 6, false)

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
  el.gold(100)
  el.text("Three Potions of Minor Health and 100 gold.")
end

# Medora Direnni — the quest NPC
add.call("Medora Direnni", "M", :char => "People1", :index => 1, :dir => 2) do |e|
  e.script("df_mq_talk(:medora)")
end

# Save events
tower.events = {}
events.each { |e| tower.events[e.id] = e }

#--- checks ---------------------------------------------------------------------
ex, ey = cp[:pos]["E"]
start = [ex, ey - 1]
fights = events.select { |e| e.pages.any? { |pg| pg.trigger == 2 } }.map { |e| [e.x, e.y] }
problems = check_plan(tower, cp, events, start, fights)
raise "Direnni Tower checks failed:\n  " + problems.join("\n  ") unless problems.empty?

save_data(tower, sprintf("Data/Map%03d.rvdata2", map_id))
L.log("Direnni Tower: map #{map_id} #{MW}x#{MH}, #{events.size} events, all reachable")
L.log("troops: Imp #{IMP_TROOP}, Spider #{SPIDER_TROOP}")
