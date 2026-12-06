# Builds "Shedungent", Nulfaga's castle in the Wrothgarian Mountains.
# A small dungeon with summoned creatures from Nulfaga's mad experiments.
# The player visits to check on Nulfaga for Queen Aubk-i (mq_nulfaga quest),
# and later returns for the unicorn horn (mq_medora quest) and the
# Mantella quest.  Rerunnable.  Editor must be closed.
#   bash tools/datatool.sh tools/data/make_shedungent.rb

eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")
L = DF::DataTool
MAP_NAME = "Shedungent"

infos = load_data("Data/MapInfos.rvdata2")
map_id = infos.keys.find { |k| infos[k].name == MAP_NAME }
unless map_id
  map_id = infos.keys.max + 1
  info = RPG::MapInfo.new
  info.name = MAP_NAME
  info.order = infos.values.map { |i| i.order }.max + 1
  infos[map_id] = info
end
backup_once(["Data/MapInfos.rvdata2"], "before-shedungent")
save_data(infos, "Data/MapInfos.rvdata2")

troops  = load_data("Data/Troops.rvdata2")
enemies = load_data("Data/Enemies.rvdata2")
items   = load_data("Data/Items.rvdata2")
weapons = load_data("Data/Weapons.rvdata2")
armors  = load_data("Data/Armors.rvdata2")

IMP_TROOP    = solo_troop(troops, enemies, "SH: Imp", "Imp")
SPIDER_TROOP = solo_troop(troops, enemies, "SH: Spider", "Spider")
save_data(troops, "Data/Troops.rvdata2")

find_id = lambda { |list, name| (1...list.size).find { |k| list[k] && list[k].name == name } or raise "no #{name}" }
POTION = find_id.call(items, "Potion of Minor Health")

#--- tile ids (tileset 3: Inside) -----------------------------------------------
STONE_FLOOR  = a5_id(21)
STONE_STAIRS = a5_id(72)
STONE_WALLS  = [80, 88, 2]
DECOR = {
  "b" => 209,                                    # barrel / crate
  "l" => 212,                                    # bookshelf
  "h" => 213,                                    # high shelf
  "k" => 192,                                    # desk / workbench
  "p" => [:tall, c_id(188), c_id(196)],          # pillar
  "g" => [:tall, c_id(169), c_id(177)],          # goddess statue
  "d" => c_id(192), "e" => c_id(193),            # altar halves
  "f" => 193,                                    # flower pot / cauldron
}

#--- Shedungent map (25 x 15) --------------------------------------------------
# Nulfaga's castle: a stone tower with a central corridor, side chambers,
# and her study at the far end.  Summoned creatures roam the halls.
#
#  ##: stone wall        .: floor
#  E:  entrance stairs   N:  Nulfaga
#  A,B,C: enemy spots    H,D: chests
#  W:  ward inscription
PLAN = [
  "#########################",    # row 0
  "#########################",    # row 1
  "#########################",    # row 2
  "#l.h..p.........p..h.ll#",    # row 3: shelves, pillars
  "#......#.......#.......#",    # row 4: side walls
  "#..A...#...B...#...C...#",    # row 5: enemy spots
  "#......#.......#.......#",    # row 6
  "#..H...........D..de...#",    # row 7: chests, altar
  "#.....p.........p......#",    # row 8: pillars
  "#.........N............#",    # row 9: Nulfaga
  "#.....p....W......p..f.#",    # row 10: ward, pillars
  "#..g...................b#",    # row 11: statue, barrel
  "############E############",   # row 12: exit
]
MW, MH = 25, [PLAN.size + 1, 14].max
smap = RPG::Map.new(MW, MH)
smap.tileset_id = 3
smap.display_name = "Shedungent"
smap.note = "Built by tools/data/make_shedungent.rb; rerun it instead of editing by hand."
smap.autoplay_bgm = true
smap.bgm = RPG::BGM.new("Dungeon2", 70, 100)
smap.specify_battleback = true
smap.battleback1_name, smap.battleback2_name = "Stone1", "Stone2"

sp = paint_plan(smap, PLAN + [" " * MW] * (MH - PLAN.size),
                :floors => { "." => [STONE_FLOOR, :stone], "E" => [STONE_STAIRS, :stone] },
                :walls  => { :stone => STONE_WALLS },
                :decor  => DECOR, :blank => " ")

# Wall-hung decor: torch sconces
[[4, 2, 166], [12, 2, 162], [20, 2, 160]].each { |x, y, t| smap.data[x, y, 2] = t }

#--- events ---------------------------------------------------------------------
events = []
add = lambda do |name, letter, opts = {}, &blk|
  x, y = sp[:pos][letter]
  raise "Shedungent: no spot #{letter}" unless x
  e = make_event(events.size + 1, "SH: #{name}", x, y, opts, &blk)
  events << e
  e
end

# Wake-in-temple on defeat: Gothway Temple of Arkay (nearest civilisation)
temple_name = "Gothway Temple of Arkay"
temple_id = infos.keys.find { |k| infos[k].name == temple_name } or raise "no map #{temple_name}"
temple = load_data(sprintf("Data/Map%03d.rvdata2", temple_id))
texit = temple.events.values.find { |e| e.name == "GG: Exit" } or raise "temple has no exit"
TX, TY = texit.x, texit.y

# Exit stairs → overworld (coordinates set when make_overworld.rb wires it)
# For now, transfer back to the overworld at a placeholder; make_overworld.rb
# will patch the exit or the event transfers to overworld coordinates.
add.call("Exit stairs", "E", :priority => 0, :trigger => 1) do |e|
  e.se("Move", 60)
  e.text("You climb the stairs and emerge into the", "cold mountain air.")
  # This gets patched by make_overworld.rb to transfer to the overworld
  e.script("$game_temp.reserve_common_event(0)") # placeholder
end

# Enemies: visible, touch-triggered
enemy = lambda do |name, letter, troop, char, index, wander|
  opts = { :char => char, :index => index, :trigger => 2, :step => false, :move => wander ? 1 : 0 }
  e = make_event(events.size + 1, "SH: #{name}", sp[:pos][letter][0], sp[:pos][letter][1], opts) do |el|
    el.battle(troop,
      lambda { el.self_switch("A") },
      lambda {
        el.recover_all
        el.text("The last thing you see is a flash of light.")
        el.text("You wake in the Temple of Arkay, battered", "but alive. Someone left you at the door.")
        el.transfer(temple_id, TX, TY - 2, 8, 0)
      },
      lambda { el.route(-1, [[13]], true, true) })
  end
  add_page(e, :self_switch => "A", :priority => 0)
  events << e
  e
end

enemy.call("Imp", "A", IMP_TROOP, "Monster3", 4, true)
enemy.call("Spider", "B", SPIDER_TROOP, "Monster2", 4, false)
enemy.call("Imp (east)", "C", IMP_TROOP, "Monster3", 4, true)

# Chests
chest = lambda do |name, letter, &blk|
  e = add.call(name, letter, :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false) do |el|
    el.se("Chest1")
    blk.call(el)
    el.self_switch("A")
  end
  add_page(e, :self_switch => "A", :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false)
end

chest.call("Supply cache", "H") do |el|
  el.item(POTION, 2)
  el.gold(80)
  el.text("Two Potions of Minor Health and 80 gold,", "left by some earlier visitor.")
end

chest.call("Alchemist's chest", "D") do |el|
  el.item(POTION, 3)
  steel_dagger = find_id.call(weapons, "Steel Dagger")
  el.script("$game_party.gain_item($data_weapons[#{steel_dagger}], 1)")
  el.text("Three Potions of Minor Health and a Steel", "Dagger, etched with protective runes.")
end

# Nulfaga — the main quest NPC
add.call("Nulfaga", "N", :char => "People1", :index => 5, :dir => 2) do |e|
  e.script("df_mq_talk(:nulfaga)")
end

# Ward inscription — flavour
add.call("Ward inscription", "W", :priority => 0) do |e|
  e.text("Words are scratched into the stone floor:", "\"Only fools and heroes come to Shedungent.\"")
end

# Save events
smap.events = {}
events.each { |e| smap.events[e.id] = e }

#--- checks ---------------------------------------------------------------------
ex, ey = sp[:pos]["E"]
start = [ex, ey - 1]
fights = events.select { |e| e.pages.any? { |pg| pg.trigger == 2 } }.map { |e| [e.x, e.y] }
problems = check_plan(smap, sp, events, start, fights)
raise "Shedungent checks failed:\n  " + problems.join("\n  ") unless problems.empty?

save_data(smap, sprintf("Data/Map%03d.rvdata2", map_id))
L.log("Shedungent: map #{map_id} #{MW}x#{MH}, #{events.size} events, all reachable")
L.log("troops: Imp #{IMP_TROOP}, Spider #{SPIDER_TROOP}")
