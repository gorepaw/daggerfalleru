# Builds "Orsinium", the orc stronghold of Gortwog.  The player visits
# for mq_dust (Dust of Restful Death) and mq_recover_letter (Emperor's
# letter), and optionally to find Barenziah's biography (mq_barenziah).
# A fortified dungeon rather than a full city — Gortwog's throne room
# plus guarded halls with loot and quest items.
# Rerunnable.  Editor must be closed.
#   bash tools/datatool.sh tools/data/make_orsinium.rb

eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")
L = DF::DataTool
MAP_NAME = "Orsinium"

infos = load_data("Data/MapInfos.rvdata2")
map_id = infos.keys.find { |k| infos[k].name == MAP_NAME }
unless map_id
  map_id = infos.keys.max + 1
  info = RPG::MapInfo.new
  info.name = MAP_NAME
  info.order = infos.values.map { |i| i.order }.max + 1
  infos[map_id] = info
end
backup_once(["Data/MapInfos.rvdata2"], "before-orsinium")
save_data(infos, "Data/MapInfos.rvdata2")

troops  = load_data("Data/Troops.rvdata2")
enemies = load_data("Data/Enemies.rvdata2")
items   = load_data("Data/Items.rvdata2")
weapons = load_data("Data/Weapons.rvdata2")
armors  = load_data("Data/Armors.rvdata2")

ORC_TROOP  = solo_troop(troops, enemies, "OR: Orc Sergeant", "Orc Sergeant")
ORC2_TROOP = solo_troop(troops, enemies, "OR: Orc Shaman", "Orc Shaman")
save_data(troops, "Data/Troops.rvdata2")

find_id = lambda { |list, name| (1...list.size).find { |k| list[k] && list[k].name == name } or raise "no #{name}" }
POTION = find_id.call(items, "Potion of Minor Health")

#--- tile ids (tileset 3: Inside) -----------------------------------------------
STONE_FLOOR  = a5_id(21)
STONE_STAIRS = a5_id(72)
RUG          = 18
STONE_WALLS  = [80, 88, 2]
DECOR = {
  "b" => 209,                                    # barrel / bone pile
  "c" => 224,                                    # coffin / crate
  "p" => [:tall, c_id(188), c_id(196)],          # pillar
  "g" => [:tall, c_id(169), c_id(177)],          # goddess statue
  "d" => c_id(192), "e" => c_id(193),            # altar halves
  "x" => [:tall, 226, 234],                      # stacked crates / bones
  "t" => [:auto1, 23],                           # table
}

#--- stronghold map (28 x 18) --------------------------------------------------
# Orsinium is a fortified orc citadel.  Gortwog holds court in the
# north chamber.  The south halls contain orc warriors, loot, and
# quest items (the Emperor's letter and Barenziah's biography).
#
#  G: Gortwog        A,B,C,D: enemy spots
#  L: Emperor's letter (mq_recover_letter)
#  K: Barenziah's biography (mq_barenziah)
#  H: supply chest   N: orc guard NPC   E: exit
PLAN = [
  "############################",    # row 0
  "############################",    # row 1
  "############################",    # row 2
  "#p....de...G...de.....p....#",    # row 3: Gortwog's throne
  "#.........................N#",    # row 4
  "#p..........,...........p..#",    # row 5
  "#...........,...............#",    # row 6
  "#...A.......,........B.....#",    # row 7: enemies
  "#...........,...............#",    # row 8
  "######..#####..#..######...#",    # row 9: dividing wall
  "#...........#..#...........#",    # row 10
  "#..H........#..#.........K.#",    # row 11: supply chest, biography
  "#...........#..#...........#",    # row 12
  "#...C.......#..#.......D...#",    # row 13: enemies
  "#...........#..#...........#",    # row 14
  "#..L........#..#...........#",    # row 15: Emperor's letter
  "#############E##############",    # row 16: exit
]
MW, MH = 28, [PLAN.size + 1, 18].max
fort = RPG::Map.new(MW, MH)
fort.tileset_id = 3
fort.display_name = "Orsinium"
fort.note = "Built by tools/data/make_orsinium.rb; rerun it instead of editing by hand."
fort.autoplay_bgm = true
fort.bgm = RPG::BGM.new("Dungeon3", 80, 100)
fort.specify_battleback = true
fort.battleback1_name, fort.battleback2_name = "Stone1", "Stone2"

cp = paint_plan(fort, PLAN + [" " * MW] * (MH - PLAN.size),
                :floors => { "." => [STONE_FLOOR, :stone], "," => [[:auto, RUG], :stone],
                             "E" => [STONE_STAIRS, :stone] },
                :walls  => { :stone => STONE_WALLS },
                :decor  => DECOR, :blank => " ")

# Wall-hung decor: torch sconces and banners
[[5, 2, 166], [13, 2, 162], [22, 2, 160], [5, 2, 166]].each { |x, y, t| fort.data[x, y, 2] = t }

#--- stronghold events ----------------------------------------------------------
events = []
add = lambda do |name, letter, opts = {}, &blk|
  x, y = cp[:pos][letter]
  raise "Orsinium: no spot #{letter}" unless x
  e = make_event(events.size + 1, "OR: #{name}", x, y, opts, &blk)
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
  e.text("You climb the iron stairs and emerge from", "the orc stronghold.")
  e.script("$game_temp.reserve_common_event(0)")
end

# Gortwog — the quest NPC
add.call("Gortwog", "G", :char => "People5", :index => 6, :dir => 2) do |e|
  e.script("df_mq_talk(:gortwog)")
end

# Orc guard NPC (flavor)
add.call("Orc Guard", "N", :char => "People4", :index => 6, :dir => 4) do |e|
  e.text("You're in Orsinium now, human. Mind your", "manners or the king will have your head.")
end

# Enemies: visible, touch-triggered
enemy = lambda do |name, letter, troop, char, index, wander|
  opts = { :char => char, :index => index, :trigger => 2, :step => false, :move => wander ? 1 : 0 }
  e = make_event(events.size + 1, "OR: #{name}", cp[:pos][letter][0], cp[:pos][letter][1], opts) do |el|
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

enemy.call("Orc Sergeant (NW)", "A", ORC_TROOP, "Monster3", 2, true)
enemy.call("Orc Sergeant (NE)", "B", ORC_TROOP, "Monster3", 2, true)
enemy.call("Orc Shaman (SW)", "C", ORC2_TROOP, "Monster3", 4, false)
enemy.call("Orc Sergeant (SE)", "D", ORC_TROOP, "Monster3", 2, true)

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
  el.gold(150)
  el.text("Three Potions of Minor Health and 150 gold.")
end

# Emperor's letter — quest item for mq_recover_letter
letter_ev = add.call("Emperor's letter", "L",
  :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false) do |e|
  e.if_script("DF.quest_active?(\"mq_recover_letter\") && DF.quest_stage(\"mq_recover_letter\") >= 1", lambda {
    e.text("An iron-bound chest. It is locked.")
  }) do
    e.text("Inside the chest, among Gortwog's papers,", "you find a letter bearing the Imperial seal.")
    e.text("This must be the Emperor's letter that", "Mynisera asked you to recover.")
    e.script("DF.quest_note(\"mq_recover_letter\", \"I found the Emperor's letter in Orsinium. I should return it to Mynisera.\")")
    e.self_switch("A")
  end
end
add_page(letter_ev, :self_switch => "A",
  :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false) do |e|
  e.text("The chest is open. The Emperor's letter", "has been recovered.")
end

# Barenziah's biography — quest item for mq_barenziah
bio_ev = add.call("Barenziah's biography", "K",
  :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false) do |e|
  e.if_script("DF.quest_active?(\"mq_barenziah\") && DF.quest_stage(\"mq_barenziah\") == 0", lambda {
    e.text("A locked chest of orc-make. Nothing of", "interest.")
  }) do
    e.text("Among scrolls and trophies, you find a", "bound manuscript: 'The Real Barenziah,")
    e.text("Volume IV.'  This is the libelous chapter", "that Queen Barenziah wants recovered.")
    e.script("DF.quest_set_stage(\"mq_barenziah\", 1)")
    e.script("DF.quest_note(\"mq_barenziah\", \"I found the chapter in Orsinium. I should return it to Barenziah in Wayrest.\")")
    e.self_switch("A")
  end
end
add_page(bio_ev, :self_switch => "A",
  :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false) do |e|
  e.text("The chest is open. The biography chapter", "has been taken.")
end

# Save events
fort.events = {}
events.each { |e| fort.events[e.id] = e }

#--- checks ---------------------------------------------------------------------
ex, ey = cp[:pos]["E"]
start = [ex, ey - 1]
fights = events.select { |e| e.pages.any? { |pg| pg.trigger == 2 } }.map { |e| [e.x, e.y] }
problems = check_plan(fort, cp, events, start, fights)
raise "Orsinium checks failed:\n  " + problems.join("\n  ") unless problems.empty?

save_data(fort, sprintf("Data/Map%03d.rvdata2", map_id))
L.log("Orsinium: map #{map_id} #{MW}x#{MH}, #{events.size} events, all reachable")
L.log("troops: Orc Sergeant #{ORC_TROOP}, Orc Shaman #{ORC2_TROOP}")
