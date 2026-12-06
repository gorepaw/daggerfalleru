# Builds "Underking's Crypt", a small dungeon east of Sentinel for the
# mq_lhotun quest (The Lost Prince).  The player finds Prince Arthago's
# journal at the end, advancing the quest to stage 1.
# Rerunnable.  Editor must be closed.
#   bash tools/datatool.sh tools/data/make_underking_crypt.rb

eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")
L = DF::DataTool
MAP_NAME = "Underking's Crypt"

infos = load_data("Data/MapInfos.rvdata2")
map_id = infos.keys.find { |k| infos[k].name == MAP_NAME }
unless map_id
  map_id = infos.keys.max + 1
  info = RPG::MapInfo.new
  info.name = MAP_NAME
  info.order = infos.values.map { |i| i.order }.max + 1
  infos[map_id] = info
end
backup_once(["Data/MapInfos.rvdata2"], "before-underking-crypt")
save_data(infos, "Data/MapInfos.rvdata2")

troops  = load_data("Data/Troops.rvdata2")
enemies = load_data("Data/Enemies.rvdata2")
items   = load_data("Data/Items.rvdata2")
weapons = load_data("Data/Weapons.rvdata2")
armors  = load_data("Data/Armors.rvdata2")

SKEL_TROOP   = solo_troop(troops, enemies, "UC: Skeletal Warrior", "Skeletal Warrior")
ZOMBIE_TROOP = solo_troop(troops, enemies, "UC: Zombie", "Zombie")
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

#--- crypt map (22 x 14) -------------------------------------------------------
# The Underking's servants dug this crypt.  Prince Arthago of Sentinel was
# held here and eventually died.  His journal sits in the last coffin.
#
#  A,B,C: enemy spots   H: supply chest   J: Arthago's coffin (journal)
PLAN = [
  "######################",    # row 0
  "######################",    # row 1
  "######################",    # row 2
  "#c.p.........p.....c#",    # row 3
  "#..........#.......b#",    # row 4
  "#..A.......#....B..b#",    # row 5: enemies
  "#..........#........#",    # row 6
  "#c.p...............c#",    # row 7
  "#..........#........#",    # row 8
  "#..H.......#...C....#",    # row 9: chest, enemy
  "#..........#........#",    # row 10
  "#c.p...J...........c#",    # row 11: journal coffin
  "##########E###########",   # row 12: exit
]
MW, MH = 22, [PLAN.size + 1, 14].max
crypt = RPG::Map.new(MW, MH)
crypt.tileset_id = 3
crypt.display_name = "Underking's Crypt"
crypt.note = "Built by tools/data/make_underking_crypt.rb; rerun it instead of editing by hand."
crypt.autoplay_bgm = true
crypt.bgm = RPG::BGM.new("Dungeon2", 70, 100)
crypt.specify_battleback = true
crypt.battleback1_name, crypt.battleback2_name = "Stone1", "Stone2"

cp = paint_plan(crypt, PLAN + [" " * MW] * (MH - PLAN.size),
                :floors => { "." => [STONE_FLOOR, :stone], "E" => [STONE_STAIRS, :stone] },
                :walls  => { :stone => STONE_WALLS },
                :decor  => DECOR, :blank => " ")

# Wall-hung decor: torch sconces
[[4, 2, 166], [10, 2, 162], [17, 2, 160]].each { |x, y, t| crypt.data[x, y, 2] = t }

#--- crypt events ---------------------------------------------------------------
events = []
add = lambda do |name, letter, opts = {}, &blk|
  x, y = cp[:pos][letter]
  raise "Underking's Crypt: no spot #{letter}" unless x
  e = make_event(events.size + 1, "UC: #{name}", x, y, opts, &blk)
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
  e.text("You climb the crumbling stairs and emerge", "into daylight.")
  e.script("$game_temp.reserve_common_event(0)")
end

# Enemies: visible, touch-triggered
enemy = lambda do |name, letter, troop, char, index, wander|
  opts = { :char => char, :index => index, :trigger => 2, :step => false, :move => wander ? 1 : 0 }
  e = make_event(events.size + 1, "UC: #{name}", cp[:pos][letter][0], cp[:pos][letter][1], opts) do |el|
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

enemy.call("Skeletal Warrior (north)", "A", SKEL_TROOP, "Monster4", 2, true)
enemy.call("Skeletal Warrior (east)", "B", SKEL_TROOP, "Monster4", 2, true)
enemy.call("Zombie", "C", ZOMBIE_TROOP, "Monster4", 0, false)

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
  el.item(POTION, 2)
  el.gold(50)
  el.text("Two Potions of Minor Health and 50 gold.")
end

# Prince Arthago's coffin — the quest objective
journal = add.call("Arthago's coffin", "J",
  :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false) do |e|
  e.if_script("DF.quest_active?(\"mq_lhotun\") && DF.quest_stage(\"mq_lhotun\") == 0", lambda {
    e.text("An ancient stone coffin. The lid is sealed", "shut. Nothing of interest.")
  }) do
    e.text("You pry open the stone coffin. Inside, the", "remains of a young man in Sentinel livery.")
    e.text("Clutched in his hands is a weathered journal.", "The last entry reads:")
    e.text("\"They told me I would be ransomed. Months have",
           "passed. The dead walk these halls and I grow")
    e.text("weaker every day. If you find this, tell my",
           "brother Lhotun that I did not forget him.\"")
    e.text("\"Arthago, Prince of Sentinel.\"")
    e.script("DF.quest_set_stage(\"mq_lhotun\", 1)")
    e.script("DF.quest_note(\"mq_lhotun\", \"I found Prince Arthago's journal in the Underking's Crypt. He died in captivity.\")")
    e.self_switch("A")
  end
end
add_page(journal, :self_switch => "A", :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false) do |e|
  e.text("The empty coffin of Prince Arthago.", "May he rest in peace.")
end

# Save events
crypt.events = {}
events.each { |e| crypt.events[e.id] = e }

#--- checks ---------------------------------------------------------------------
ex, ey = cp[:pos]["E"]
start = [ex, ey - 1]
fights = events.select { |e| e.pages.any? { |pg| pg.trigger == 2 } }.map { |e| [e.x, e.y] }
problems = check_plan(crypt, cp, events, start, fights)
raise "Underking's Crypt checks failed:\n  " + problems.join("\n  ") unless problems.empty?

save_data(crypt, sprintf("Data/Map%03d.rvdata2", map_id))
L.log("Underking's Crypt: map #{map_id} #{MW}x#{MH}, #{events.size} events, all reachable")
L.log("troops: Skeletal Warrior #{SKEL_TROOP}, Zombie #{ZOMBIE_TROOP}")
