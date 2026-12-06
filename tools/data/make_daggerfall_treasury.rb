# Builds "Daggerfall Treasury", the vault beneath Castle Daggerfall where
# the Totem of Tiber Septim is kept.  The player retrieves the Totem here
# (mq_totem) and chooses which faction to deliver it to.
# Also patches the treasury door in Castle Daggerfall to open when mq_totem
# is active.
# Rerunnable.  Editor must be closed.
#   bash tools/datatool.sh tools/data/make_daggerfall_treasury.rb

eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")
L = DF::DataTool
MAP_NAME = "Daggerfall Treasury"

infos = load_data("Data/MapInfos.rvdata2")
map_id = infos.keys.find { |k| infos[k].name == MAP_NAME }
unless map_id
  map_id = infos.keys.max + 1
  info = RPG::MapInfo.new
  info.name = MAP_NAME
  info.order = infos.values.map { |i| i.order }.max + 1
  infos[map_id] = info
end
backup_once(["Data/MapInfos.rvdata2"], "before-daggerfall-treasury")
save_data(infos, "Data/MapInfos.rvdata2")

troops  = load_data("Data/Troops.rvdata2")
enemies = load_data("Data/Enemies.rvdata2")

GUARD_TROOP = solo_troop(troops, enemies, "DT: Guard", "Orc Sergeant")
save_data(troops, "Data/Troops.rvdata2")

items = load_data("Data/Items.rvdata2")
find_id = lambda { |list, name| (1...list.size).find { |k| list[k] && list[k].name == name } or raise "no #{name}" }
POTION = find_id.call(items, "Potion of Minor Health")

#--- tile ids (tileset 3: Inside) -----------------------------------------------
STONE_FLOOR  = a5_id(20)
STONE_STAIRS = a5_id(72)
IN_WALLS = { :stone => [80, 88, 2] }
IN_DECOR = {
  "t" => [:auto1, 23],
  "p" => [:tall, c_id(188), c_id(196)],
  "c" => 224,
  "b" => 209,
  "d" => c_id(192), "e" => c_id(193),
}

#--- treasury map (15 x 12) -----------------------------------------------------
# A small vault.  The Totem (K) is on a pedestal at the north end.
# Two guards (A,B) patrol.  A chest (H) has some loot.
#
#  K: Totem pedestal   A,B: guard enemies   H: loot chest   E: exit
PLAN = [
  "###############",    # row 0
  "###############",    # row 1
  "###############",    # row 2
  "#p.de..K..de..#",    # row 3: Totem pedestal
  "#.............#",    # row 4
  "#p..c.....c.p.#",    # row 5
  "#.............#",    # row 6
  "#...A.....B...#",    # row 7: guards
  "#.............#",    # row 8
  "#.H...........#",    # row 9: loot chest
  "#######E#######",    # row 10: exit
]
MW, MH = 15, [PLAN.size + 1, 12].max
vault = RPG::Map.new(MW, MH)
vault.tileset_id = 3
vault.display_name = "Daggerfall Treasury"
vault.note = "Built by tools/data/make_daggerfall_treasury.rb; rerun it instead of editing by hand."
vault.autoplay_bgm = true
vault.bgm = RPG::BGM.new("Dungeon1", 60, 100)
vault.specify_battleback = true
vault.battleback1_name, vault.battleback2_name = "Stone1", "Stone2"

cp = paint_plan(vault, PLAN + [" " * MW] * (MH - PLAN.size),
                :floors => { "." => [STONE_FLOOR, :stone], "E" => [STONE_STAIRS, :stone] },
                :walls  => { :stone => IN_WALLS[:stone] },
                :decor  => IN_DECOR, :blank => " ")

# Wall-hung decor
[[3, 2, 166], [7, 2, 162], [11, 2, 160]].each { |x, y, t| vault.data[x, y, 2] = t }

#--- vault events ---------------------------------------------------------------
events = []
add = lambda do |name, letter, opts = {}, &blk|
  x, y = cp[:pos][letter]
  raise "Daggerfall Treasury: no spot #{letter}" unless x
  e = make_event(events.size + 1, "DFT: #{name}", x, y, opts, &blk)
  events << e
  e
end

# Wake-in-temple on defeat
temple_name = "Gothway Temple of Arkay"
temple_id = infos.keys.find { |k| infos[k].name == temple_name } or raise "no map #{temple_name}"
temple = load_data(sprintf("Data/Map%03d.rvdata2", temple_id))
texit = temple.events.values.find { |e| e.name == "GG: Exit" } or raise "temple has no exit"
TX, TY = texit.x, texit.y

# Exit stairs → Castle Daggerfall (patched below)
add.call("Exit stairs", "E", :priority => 0, :trigger => 1) do |e|
  e.se("Move", 60)
  e.text("You climb back up into the castle.", "")
  e.script("$game_temp.reserve_common_event(0)")
end

# Totem pedestal — the mq_totem quest objective
totem_ev = add.call("Totem pedestal", "K",
  :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false) do |e|
  e.if_script("DF.quest_active?(\"mq_totem\") && !DF::MainQuest.past?(:totem_obtained)", lambda {
    e.text("An ornate display case. It is locked.", "")
  }) do
    e.se("Chest1")
    e.text("You open the case and take the Totem of", "Tiber Septim. It hums with ancient power.")
    e.text("A voice echoes from the Totem itself:", "\"Only Crowned Heads will hold me True.\"")
    e.script("DF::MainQuest.advance(:totem_obtained)")
    e.script("DF.quest_note(\"mq_totem\", \"I have the Totem of Tiber Septim. Many powers would pay dearly for it.\")")
    e.text("You must choose who to deliver the Totem", "to. This choice will shape the ending.")
    e.script("df_mq_totem_choice")
    e.self_switch("A")
  end
end
add_page(totem_ev, :self_switch => "A",
  :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false) do |e|
  e.text("The empty display case. You took the Totem.", "")
end

# Guard enemies
enemy = lambda do |name, letter, troop, char, index, wander|
  opts = { :char => char, :index => index, :trigger => 2, :step => false, :move => wander ? 1 : 0 }
  e = make_event(events.size + 1, "DFT: #{name}", cp[:pos][letter][0], cp[:pos][letter][1], opts) do |el|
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

# Loot chest
chest_ev = add.call("Loot chest", "H",
  :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false) do |el|
  el.se("Chest1")
  el.item(POTION, 2)
  el.gold(300)
  el.text("Two Potions of Minor Health and 300 gold.")
  el.self_switch("A")
end
add_page(chest_ev, :self_switch => "A",
  :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false)

# Save events
vault.events = {}
events.each { |e| vault.events[e.id] = e }

#--- checks ---------------------------------------------------------------------
ex, ey = cp[:pos]["E"]
start = [ex, ey - 1]
fights = events.select { |e| e.pages.any? { |pg| pg.trigger == 2 } }.map { |e| [e.x, e.y] }
problems = check_plan(vault, cp, events, start, fights)
raise "Daggerfall Treasury checks failed:\n  " + problems.join("\n  ") unless problems.empty?

save_data(vault, sprintf("Data/Map%03d.rvdata2", map_id))

#--- Patch Castle Daggerfall treasury door -------------------------------------
# The treasury door in Castle Daggerfall currently just says "locked."
# When mq_totem is active, it should open and transfer to this vault.
castle_name = "Castle Daggerfall"
castle_id = infos.keys.find { |k| infos[k].name == castle_name } or raise "no map #{castle_name}"
castle_map = load_data(sprintf("Data/Map%03d.rvdata2", castle_id))

treasury_door = castle_map.events.values.find { |e| e.name == "DF: Treasury door" }
if treasury_door
  treasury_door.pages = []
  # Page 1: quest active → opens
  pg = RPG::Event::Page.new
  pg.trigger = 0
  pg.graphic.character_name = "!Door1"
  pg.graphic.character_index = 0
  pg.graphic.pattern = 0
  pg.graphic.direction = 2
  pg.priority_type = 1
  cond = RPG::Event::Page::Condition.new
  cond.switch1_valid = true
  cond.switch1_id = 21  # main quest active
  pg.condition = cond
  el = EventList.new
  el.if_script("DF.quest_active?(\"mq_totem\")",
    lambda {
      el.text("A heavy iron door, locked fast.", "The treasury of Castle Daggerfall.")
    }) do
    el.se("Open1")
    el.text("The treasury door is unlocked.", "You descend into the vault.")
    el.transfer(map_id, ex, ey - 1, 8, 0)
  end
  pg.list = el.list
  treasury_door.pages << pg

  # Page 2: default (locked)
  pg2 = RPG::Event::Page.new
  pg2.trigger = 0
  pg2.graphic.character_name = "!Door1"
  pg2.graphic.character_index = 0
  pg2.graphic.pattern = 0
  pg2.graphic.direction = 2
  pg2.priority_type = 1
  el2 = EventList.new
  el2.text("A heavy iron door, locked fast.", "The treasury of Castle Daggerfall.")
  pg2.list = el2.list
  treasury_door.pages << pg2

  save_data(castle_map, sprintf("Data/Map%03d.rvdata2", castle_id))
  L.log("Daggerfall Treasury: patched treasury door in Castle Daggerfall (map #{castle_id})")
else
  L.log("WARNING: no 'DAG: Treasury door' event found in Castle Daggerfall")
end

#--- Patch exit stairs to return to Castle Daggerfall --------------------------
if treasury_door
  vault2 = load_data(sprintf("Data/Map%03d.rvdata2", map_id))
  vault_exit = vault2.events.values.find { |e| e.name == "DFT: Exit stairs" }
  if vault_exit
    vault_exit.pages = [RPG::Event::Page.new]
    pg = vault_exit.pages[0]
    pg.trigger = 1
    pg.priority_type = 0
    el = EventList.new
    el.se("Move", 60)
    el.text("You climb back up into the castle.", "")
    el.transfer(castle_id, treasury_door.x, treasury_door.y + 1, 2, 0)
    pg.list = el.list
    save_data(vault2, sprintf("Data/Map%03d.rvdata2", map_id))
    L.log("Daggerfall Treasury: exit → Castle Daggerfall (#{treasury_door.x}, #{treasury_door.y + 1})")
  end
end

L.log("Daggerfall Treasury: map #{map_id} #{MW}x#{MH}, #{events.size} events, all reachable")
L.log("troops: Guard #{GUARD_TROOP}")
