# Builds Gothway Garden: the town map (hedge-walled, square with a well, roads to
# the west and east gates) and five interiors (inn, general store, smithy, temple
# of Arkay, Fighters Guild hall), with their doors, shops, services and townsfolk,
# plus the places of the guild's town contracts (src/content/gothway_contracts.rb):
# the store cellar (rats) and the orchard outside the east gate (an orc), and
# troops "GG: Rat" and "GG: Orc". Rerunnable: rebuilds all eight maps. The inn is the existing "Gothway Inn" map;
# the other interiors are made (or found by name) under the town in the map tree.
# Editor must be closed. Afterwards rerun make_test_room.rb (it puts the dev
# crystal back in the inn):
#   bash tools/datatool.sh tools/data/make_gothway.rb
#   bash tools/datatool.sh tools/data/make_test_room.rb

eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")
L = DF::DataTool
TOWN_NAME = "Gothway Garden"
HOLD_NAME = "Privateer's Hold"
ARRIVAL   = [5, 18, 6]             # inside the west gate, facing east (the hold's exit leads here)
TEMPLE    = 21                     # Arkay
GUILD     = 41                     # Fighters Guild
CELLAR    = ["fg_cellar", 401]     # contract key and switch (docs/ids.md)
ORCHARD   = ["fg_orchard", 402]

infos = load_data("Data/MapInfos.rvdata2")
town_id = infos.keys.find { |k| infos[k].name == TOWN_NAME } or raise "no map named #{TOWN_NAME}"
hold_id = infos.keys.find { |k| infos[k].name == HOLD_NAME } or raise "no map named #{HOLD_NAME}"
INTERIORS = ["Gothway Inn", "Gothway General Store", "Gothway Smithy", "Gothway Temple of Arkay", "Gothway Fighters Guild"]
interior_ids = {}
INTERIORS.each do |name|
  id = infos.keys.find { |k| infos[k].name == name }
  unless id
    id = infos.keys.max + 1
    info = RPG::MapInfo.new
    info.name = name
    info.order = infos.values.map { |i| i.order }.max + 1
    infos[id] = info
  end
  infos[id].parent_id = town_id
  interior_ids[name] = id
end
# Contract places: the cellar (under the store in the map tree) and the orchard.
CELLAR_NAME, ORCHARD_NAME = "Gothway Store Cellar", "Gothway Orchard"
[[CELLAR_NAME, interior_ids["Gothway General Store"]], [ORCHARD_NAME, town_id]].each do |name, parent|
  id = infos.keys.find { |k| infos[k].name == name }
  unless id
    id = infos.keys.max + 1
    info = RPG::MapInfo.new
    info.name = name
    info.order = infos.values.map { |i| i.order }.max + 1
    infos[id] = info
  end
  infos[id].parent_id = parent
  interior_ids[name] = id
end
backup_once(["Data/MapInfos.rvdata2"] + ([town_id] + interior_ids.values).map { |i| sprintf("Data/Map%03d.rvdata2", i) }, "before-gothway")
backup_once(["Data/Troops.rvdata2", "Data/Map009.rvdata2", "Data/Map012.rvdata2", sprintf("Data/Map%03d.rvdata2", town_id)], "before-gothway-contracts")
save_data(infos, "Data/MapInfos.rvdata2")
cellar_id, orchard_id = interior_ids[CELLAR_NAME], interior_ids[ORCHARD_NAME]
troops, enemies = load_data("Data/Troops.rvdata2"), load_data("Data/Enemies.rvdata2")
RAT_TROOP = solo_troop(troops, enemies, "GG: Rat", "Rat")
ORC_TROOP = solo_troop(troops, enemies, "GG: Orc", "Orc")
save_data(troops, "Data/Troops.rvdata2")
items, weapons, armors = load_data("Data/Items.rvdata2"), load_data("Data/Weapons.rvdata2"), load_data("Data/Armors.rvdata2")
find_id = lambda { |list, name| (1...list.size).find { |k| list[k] && list[k].name == name } or raise "no #{name}" }
POTION = find_id.call(items, "Potion of Minor Health")

#--- shared event pieces ------------------------------------------------------------
# Door on a building wall: player touch. to: [map, x, y, dir], or nil when locked.
# hours: shop-hours key (closed outside them).
def door_event(id, name, x, y, to, opts = {})
  make_event(id, name, x, y, :char => opts[:char] || "!Door1", :index => opts[:index] || 0, :pattern => 0,
             :walk => false, :trigger => 1) do |e|
    unless to
      e.text(opts[:locked] || "The door is locked.")
      next
    end
    enter = lambda do
      e.se("Open1")
      e.route(0, [[17], [15, [3]], [18], [15, [3]], [19], [15, [3]]])
      e.transfer(to[0], to[1], to[2], to[3], 0)
    end
    if opts[:hours]
      o, c = DF::CalendarConfig::SHOP_HOURS[opts[:hours]]
      e.if_script("DF.cal.shop_open?(#{opts[:hours].inspect})", lambda {
        e.text("The door is locked. A sign reads:", sprintf("\"Open from %d:00 to %d:00.\"", o, c))
      }) { enter.call }
    else
      enter.call
    end
  end
end

# Talking NPC. lines: one message box per entry (an array of lines). Block adds more.
def npc_event(id, name, x, y, char, index, lines, opts = {})
  make_event(id, name, x, y, :char => char, :index => index, :dir => opts[:dir] || 2,
             :move => opts[:wander] ? 1 : 0, :freq => 2) do |e|
    lines.each { |box| e.text(*box) }
    yield e if block_given?
  end
end

# Shop processing. goods: [[:item|:weapon|:armor, id], ...]
def shop(e, goods)
  types = { :item => 0, :weapon => 1, :armor => 2 }
  goods.each_with_index do |(t, id), i|
    e.cmd(i == 0 ? 302 : 605, [types[t], id, 0, 0, false])
  end
end

def map_for(w, h, tileset, display, note)
  m = RPG::Map.new(w, h)
  m.tileset_id = tileset
  m.display_name = display
  m.note = note
  m
end

#=====================================================================================
# Interiors (tileset 3: Inside_A2/A4/A5/B/C)
#=====================================================================================
WOOD_FLOOR  = a5_id(16)
STONE_FLOOR = a5_id(20)
CELLAR_FLOOR = a5_id(21)           # grey flagstones
WOOD_STAIRS = a5_id(64)
STONE_STAIRS = a5_id(72)
RUG         = 18                   # Inside_A2 Rug (autotile)
TABLE       = 23                   # Inside_A2 Table (layer-1 autotile; counters too)
IN_WALLS = { :wood => [96, 104, 2],     # Inside_A4 Wall (Wood)
             :stone => [80, 88, 2] }    # Inside_A4 Wall (Stone)
IN_DECOR = {
  "t" => [:auto1, TABLE], "s" => 104, "b" => 209, "c" => 224,
  "m" => [:tall, 80, 88],                      # bed
  "h" => [:tall, 65, 73], "j" => [:tall, 64, 72], "k" => [:tall, 68, 76], "l" => [:tall, 69, 77],  # shelves
  "f" => c_id(85),                             # potted plant
  "a" => c_id(160), "q" => c_id(162),          # armor stands
  "w" => c_id(144),                            # sword rack
  "r" => [:wide, c_id(148), c_id(149)],        # blacksmith's table
  "u" => c_id(150),                            # large basin
  "v" => [:tall, c_id(174), c_id(182)],        # crate with swords
  "g" => [:tall, c_id(169), c_id(177)],        # goddess statue
  "p" => [:tall, c_id(188), c_id(196)],        # pillar
  "d" => c_id(192), "e" => c_id(193),          # church table (altar halves)
  "x" => [:tall, 226, 234],                    # stacked crates
}

# Each interior: plan, wall style, floors, events. X = exit (bottom wall gap).
# Wall-hung tiles (notices, swords) go on the face row above an event or floor.
interiors = {}
interiors["Gothway Inn"] = {
  :walls => :wood, :floors => { "." => [WOOD_FLOOR, :wood] }, :bgm => nil,
  :display => "The Gull and Garden",
  :plan => [
    "####################",
    "####################",
    "####################",
    "#bb...K.....#.....c#",
    "#...ttttt...#.m..m.#",
    "#.......L...#......#",
    "#.stts..stts.......#",
    "#..tt....tt.#......#",
    "#...........#.m..m.#",
    "#f.....P....#......#",
    "#...........#...Q..#",
    "#####X##############",
  ] }
interiors["Gothway General Store"] = {
  :walls => :wood, :floors => { "." => [WOOD_FLOOR, :wood], "D" => [WOOD_STAIRS, :wood] }, :display => "Gothway General Store",
  :plan => [
    "    ############    ",
    "    ############    ",
    "    ############    ",
    "    #hjhk...lhD#    ",
    "    #..K.......#    ",
    "    #.tttt...xx#    ",
    "    #..........#    ",
    "    #f.......bb#    ",
    "    #..........#    ",
    "    #####X######    ",
  ] }
interiors["Gothway Smithy"] = {
  :walls => :stone, :floors => { "." => [STONE_FLOOR, :stone] }, :display => "Gothway Smithy",
  :plan => [
    "    ############    ",
    "    ############    ",
    "    ############    ",
    "    #aq.w.r.u.v#    ",
    "    #......K...#    ",
    "    #..tttttt..#    ",
    "    #..........#    ",
    "    #c........b#    ",
    "    #..........#    ",
    "    #####X######    ",
  ] }
interiors["Gothway Temple of Arkay"] = {
  :walls => :stone, :floors => { "." => [STONE_FLOOR, :stone], "," => [[:auto, RUG], :stone] },
  :display => "Temple of Arkay",
  :plan => [
    "  ################  ",
    "  ################  ",
    "  ################  ",
    "  #p.....gg.....p#  ",
    "  #......K.......#  ",
    "  #.....de.......#  ",
    "  #......,.......#  ",
    "  #.ttt..,...ttt.#  ",
    "  #......,.......#  ",
    "  #.ttt..,...ttt.#  ",
    "  #......,....A..#  ",
    "  #p.....,......p#  ",
    "  #######X########  ",
  ] }
interiors["Gothway Fighters Guild"] = {
  :walls => :wood, :floors => { "." => [WOOD_FLOOR, :wood] }, :display => "Fighters Guild",
  :plan => [
    "####################",
    "####################",
    "####################",
    "#w.....N..G.......x#",
    "#.................b#",
    "#..tt..........D...#",
    "#.stts.............#",
    "#..tt.....M........#",
    "#..................#",
    "#b.................#",
    "#..................#",
    "#########X##########",
  ] }

# Store cellar (contract "Rats in the Store Cellar"): U = stairs up to the store, A B C rats.
interiors[CELLAR_NAME] = {
  :walls => :stone, :floors => { "." => [CELLAR_FLOOR, :stone], "U" => [STONE_STAIRS, :stone] },
  :display => "Store Cellar", :entry => "U",
  :plan => [
    "####################",
    "####################",
    "####################",
    "#xbb.U.......bx.b.c#",
    "#..................#",
    "#..A......c.....B..#",
    "#c...x........c....#",
    "#b.........x.......#",
    "#....b...........cb#",
    "#..........C.......#",
    "#cb..x.....bb.....c#",
    "####################",
  ] }

# Wall-hung extras (layer 2 on the face row): [x, y, tile]
WALL_HUNG = {
  "Gothway Inn" => [[3, 2, 166], [9, 2, 160]],              # painting, clock
  "Gothway Fighters Guild" => [[7, 2, 162], [3, 2, 192], [4, 2, 193], [14, 2, 193], [15, 2, 192]],  # notice, shields, swords
  "Gothway Temple of Arkay" => [[8, 2, 35], [9, 2, 35]],     # stained glass
  "Gothway Smithy" => [[6, 2, 193]],
}

#=====================================================================================
# Town exterior (tileset 2: Outside_A1-A5/B/C)
#=====================================================================================
TW, TH = 50, 38
GRASS = a5_id(16)                  # A5 Meadow
FIELD = a5_id(72)                  # A5 Farm Field
ROAD  = 18                         # A2 Road (Meadow)
COBBLE = 19                        # A2 Cobblestones
HEDGE = [86, 94, 1]                # A4 Hedge: top, face, face height
OUT_DECOR = {
  "t" => [:tall, 93, 101],         # tree
  "f" => 96, "k" => 97, "y" => 98, # flowers
  "o" => 75, "b" => 77, "c" => 116, "w" => 106, "u" => 92, "j" => 102,  # well, barrel, crate, firewood, stump, bush
  "g" => 118, "i" => 126, "e" => 119,   # goods crates
  "p" => 108, "s" => 104,          # crops, scarecrow
  "n" => 73,                       # sign
}
grid = Array.new(TH) { Array.new(TW, ".") }
fill = lambda { |x0, y0, x1, y1, ch| (y0..y1).each { |y| (x0..x1).each { |x| grid[y][x] = ch } } }
# hedge ring, 2 thick, with west and east gates on the main road
fill.call(3, 3, 46, 4, "#"); fill.call(3, 33, 46, 34, "#")
fill.call(3, 3, 4, 34, "#"); fill.call(45, 3, 46, 34, "#")
fill.call(0, 18, 49, 19, "=")                  # main road (through both gates)
fill.call(24, 8, 25, 32, "=")                  # north-south road
fill.call(19, 14, 30, 23, ":")                 # town square
fill.call(17, 29, 22, 31, "_")                 # garden plot
# Buildings: [name, x, y, w, roof rows, wall rows, roof kind, wall kind, door dx, sign, door opts]
BUILDINGS = [
  ["Gothway Inn",             7,  6, 9, 3, 2, 64, 72, 4, 6,  {}],
  ["Gothway General Store",   18, 6, 5, 3, 2, 67, 73, 2, 4,  { :hours => :default }],
  ["Gothway Smithy",          27, 6, 6, 3, 2, 54, 58, 2, 2,  { :hours => :default }],
  ["Gothway Temple of Arkay", 35, 5, 9, 4, 2, 68, 76, 4, nil, { :char => "!Door2" }],
  ["Gothway Fighters Guild",  7, 24, 9, 3, 2, 51, 59, 4, 15, { :hours => :guild }],
  ["House (Aldane)",          28, 24, 5, 3, 2, 48, 56, 2, nil, { :locked => "Locked. Someone inside calls, \"We're closed!\"" }],
  ["House (Wren)",            36, 24, 6, 3, 2, 48, 57, 3, nil, { :locked => "The door is locked." }],
]
BUILDINGS.each do |name, x, y, w, rh, wh, *_|
  fill.call(x, y, x + w - 1, y + rh + wh - 1, " ")
end
# paths from each door to the road or square
BUILDINGS.each do |name, x, y, w, rh, wh, rk, wk, ddx, *_|
  dx, dy = x + ddx, y + rh + wh                  # tile in front of the door
  ys = dy < 18 ? (dy..17) : (20..dy)
  ys.each { |yy| grid[yy][dx] = "=" if grid[yy][dx] == "." }
end
# decor
[[6, 6], [6, 11], [16, 12], [44, 12], [44, 22], [6, 31], [26, 31], [34, 31], [44, 31], [17, 20], [43, 16],
 [1, 2], [8, 1], [20, 1], [33, 1], [47, 2], [48, 9], [1, 10], [1, 26], [48, 28], [12, 36], [30, 36], [40, 36], [2, 36]].each { |x, y| grid[y][x] = "t" }
[[7, 11], [8, 12], [34, 11], [35, 12], [44, 11], [43, 11], [36, 29], [41, 29]].each { |x, y| grid[y][x] = "f" }
[[12, 11], [37, 11], [42, 12], [33, 22]].each { |x, y| grid[y][x] = "k" }
[[29, 30], [14, 30]].each { |x, y| grid[y][x] = "y" }
[[16, 10], [16, 11]].each { |x, y| grid[y][x] = "b" }
[[26, 11], [33, 10]].each { |x, y| grid[y][x] = "c" }
[[34, 9]].each { |x, y| grid[y][x] = "w" }
[[28, 21], [28, 22]].each { |x, y| grid[y][x] = ["g", "i"][y % 2] }
grid[21][29] = "e"
[[18, 30], [19, 30], [20, 30], [21, 30], [18, 31], [20, 31]].each { |x, y| grid[y][x] = "p" }
grid[29][22] = "s"
[[5, 21], [44, 26]].each { |x, y| grid[y][x] = "u" }
[[16, 26], [16, 27], [33, 27], [42, 26]].each { |x, y| grid[y][x] = "j" }
# outdoor event spots
SPOTS = { "G" => [6, 16], "H" => [43, 21], "F" => [19, 29], "C" => [21, 20], "B" => [13, 12],
          "V" => [29, 22], "T" => [37, 14], "W" => [23, 16], "N" => [27, 17] }
SPOTS.each { |l, (x, y)| grid[y][x] = l }
# event spots on decor: the well and the sign get events on top of their tile
TOWN_DECOR_UNDER = { "W" => 75, "N" => 73 }

town = map_for(TW, TH, 2, TOWN_NAME, "<outdoor> Built by tools/data/make_gothway.rb; rerun it instead of editing by hand.")
town.autoplay_bgm = true
town.bgm = RPG::BGM.new("Town1", 90, 100)
tplan = paint_plan(town, grid.map { |r| r.join }, :floors => { "." => [GRASS, :hedge], "=" => [[:auto, ROAD], :hedge],
                     ":" => [[:auto, COBBLE], :hedge], "_" => [FIELD, :hedge] },
                   :walls => { :hedge => HEDGE }, :decor => OUT_DECOR, :blank => " ")
TOWN_DECOR_UNDER.each { |l, t| x, y = SPOTS[l]; town.data[x, y, 2] = t }

# Draw the buildings: roof and wall autotiles (A3 uses the 16-shape wall rule), windows,
# sign next to the door, chimney.
doors = {}
BUILDINGS.each do |name, x, y, w, rh, wh, rk, wk, ddx, sign, dopts|
  part = lambda { |xx, yy| xx >= x && xx < x + w && yy >= y && yy < y + rh + wh ? (yy < y + rh ? :roof : :wall) : nil }
  (y...(y + rh + wh)).each do |yy|
    (x...(x + w)).each do |xx|
      pt = part.call(xx, yy)
      same = lambda { |dx, dy| part.call(xx + dx, yy + dy) == pt }
      town.data[xx, yy, 0] = autotile_id(pt == :roof ? rk : wk, wall_shape(same))
      town.data[xx, yy, 1] = 0
      town.data[xx, yy, 2] = 0
    end
  end
  wall_y = y + rh                                  # upper wall row
  (x...(x + w)).each do |xx|
    next if (xx - (x + ddx)).abs < 2 || xx == x || xx == x + w - 1
    town.data[xx, wall_y, 2] = name =~ /Temple/ ? 43 : (xx.even? ? 33 : 34)   # windows (flower boxes), stained glass
  end
  town.data[x + ddx + 1, wall_y, 2] = sign if sign
  town.data[x + w - 2, y, 2] = 64 if rh >= 3 && name !~ /Temple/  # chimney
  doors[name] = [x + ddx, y + rh + wh - 1, dopts]
end

#--- interiors: paint, then events ------------------------------------------------
interior_maps = {}
exits = {}
interiors.each do |name, d|
  plan_rows = d[:plan]
  h = [plan_rows.size + 1, 13].max
  m = map_for(20, h, 3, d[:display], "Built by tools/data/make_gothway.rb; rerun it instead of editing by hand.")
  rows = plan_rows
  floors = d[:floors].merge("X" => [d[:floors]["."][0], d[:walls]])
  ip = paint_plan(m, rows + [" " * 20] * (h - rows.size), :floors => floors, :walls => { d[:walls] => IN_WALLS[d[:walls]] },
                  :decor => IN_DECOR, :blank => " ")
  (WALL_HUNG[name] || []).each { |x, y, t| m.data[x, y, 2] = t }
  interior_maps[name] = [m, ip]
  exits[name] = ip[:pos]["X"]
end

# Door targets: the tile above each interior's exit, facing up; exits lead to the tile in front of the door.
town_events = []
add_town = lambda { |e| town_events << e; e }
BUILDINGS.each do |name, x, y, w, rh, wh, rk, wk, ddx, sign, dopts|
  dx, dy, opts = doors[name]
  to = interior_ids[name] ? [interior_ids[name], exits[name][0], exits[name][1] - 1, 8] : nil
  add_town.call(door_event(town_events.size + 1, "GG: Door: #{name}", dx, dy, to, opts))
end

hold = load_data(sprintf("Data/Map%03d.rvdata2", hold_id))
hold_exit = hold.events.values.find { |e| e.name == "PH: Exit stairs" } or raise "hold has no exit stairs event"
[18, 19].each do |gy|
  add_town.call(make_event(town_events.size + 1, "GG: Road west (to the hold)", 0, gy, :priority => 0, :trigger => 1) do |e|
    e.text("The road west runs back down to the sea caves", "of Privateer's Hold.")
    e.choices(["Go back to the hold", "Stay in town"]) do |i|
      if i == 0 then e.transfer(hold_id, hold_exit.x, hold_exit.y + 1, 2, 0)
      else e.route(-1, [[3]], true, true)
      end
    end
  end)
  add_town.call(make_event(town_events.size + 1, "GG: Road east", TW - 1, gy, :priority => 0, :trigger => 1) do |e|
    e.transfer(orchard_id, 1, gy - 7, 6, 0)
  end)
end

say = lambda { |name, l, char, idx, lines, opts = {}, &blk| x, y = SPOTS[l]; add_town.call(npc_event(town_events.size + 1, "GG: #{name}", x, y, char, idx, lines, opts, &blk)) }
say.call("Gate guard (west)", "G", "People4", 6, [["Welcome to Gothway Garden. Keep your blade", "sheathed inside the hedge and we'll get along."],
  ["The inn's north of the road. Temple's in the", "north-east corner, guild hall's to the south."]])
say.call("Gate guard (east)", "H", "People4", 7, []) do |e|
  e.script(%q{df_watch(518, :line => "East road runs past the Ostler orchard\nand on into the hills. I'd not walk it alone.")})
end
say.call("Farmer", "F", "People3", 5, [["Oswin Ostler. Best soil on the coast, this.", "The hedge keeps the salt wind off the beans."]]) do |e|
  e.if_script("DF.quest_done?(#{ORCHARD[0].inspect}) || DF.quest_stage(#{ORCHARD[0].inspect}) >= 1", lambda {
    e.text("Our orchard's out past the east gate. Or it was,", "till that orc moved in. I've asked the guild", "for help.")
  }) { e.text("The guild ran that orc off. The orchard's", "ours again. Come autumn, the cider's on me.") }
end
say.call("Child", "C", "People5", 0, [["Are you from the shipwreck? Did you see a sea", "serpent? I bet you saw a sea serpent."]], :wander => true)
say.call("Beggar", "B", "People5", 6, [["Spare a coin for an old sailor?"]]) do |e|
  e.choices(["Give 1 gold", "Not today"]) do |i|
    next unless i == 0
    e.if_script("$game_party.gold >= 1", lambda { e.text("You've nothing to give. He shrugs. \"Nor me.\"") }) do
      e.gold(-1)
      e.text("\"Arkay keep you, friend.\"")
    end
  end
end
say.call("Fruit seller", "V", "People6", 3, [["Apples! Turnips! Fresh from the plots!", "...Nothing today? Suit yourself."]], :dir => 2)
say.call("Townswoman", "T", "People6", 1, []) do |e|
  e.script(<<-'RUBY'.gsub(/^ {4}/, "").chomp)
    df_topics("OW: Gothway Garden",
      :greeting => "A townswoman stops to chat.",
      :rumors => [
        "The temple bell rings at dawn.\nYou get used to it. Eventually.",
        "The Fighters Guild always wants hands.\nAsk at the hall by the square.",
        "Oswin's beans are the pride of the coast,\nto hear him tell it.",
      ])
  RUBY
end
wx, wy = SPOTS["W"]
add_town.call(make_event(town_events.size + 1, "GG: Well", wx, wy) { |e| e.text("The water is cold and clean.") })
nx, ny = SPOTS["N"]
add_town.call(make_event(town_events.size + 1, "GG: Town notice", nx, ny) do |e|
  e.text("TOWN NOTICE", "The Fighters Guild seeks able hands.", "Inquire at the guild hall, south of the square.")
  e.text("By order of the warden: no brawling, no", "livestock in the square, no fires in the hedge.")
end)
# Brisienna's letter: a page delivers it shortly after arriving from the hold.
letter_ev = make_event(town_events.size + 1, "GG: Brisienna's letter",
                       ARRIVAL[0], ARRIVAL[1], :priority => 0, :trigger => 4) do |e|
  e.if_script("DF::MainQuest.past?(:hold_escaped) && !DF::MainQuest.letter_received?(:brisienna)") do
    e.wait(60)
    e.script("df_mq_letter(:brisienna)")
    e.self_switch("A")
  end
end
add_page(letter_ev, :self_switch => "A", :priority => 0)
add_town.call(letter_ev)
town.events = {}
town_events.each { |e| town.events[e.id] = e }

#--- interior events ----------------------------------------------------------------
ievents = Hash.new { |h, k| h[k] = [] }
iadd = lambda do |name, label, letter, opts = {}, &blk|
  raise "#{name}: no #{letter}" unless interior_maps[name][1][:pos][letter]
  x, y = interior_maps[name][1][:pos][letter]
  e = make_event(ievents[name].size + 1, "GG: #{label}", x, y, opts, &blk)
  ievents[name] << e
  e
end
INTERIORS.each do |name|
  dx, dy = doors[name]
  iadd.call(name, "Exit", "X", :priority => 0, :trigger => 1) do |e|
    e.se("Move", 60)
    e.transfer(town_id, dx, dy + 1, 2, 0)
  end
end

inn = "Gothway Inn"
iadd.call(inn, "Innkeeper", "K", :char => "People2", :index => 4) do |e|
  e.text("Welcome to the Gull and Garden.", "What'll it be?")
  e.choices(["Rent a room (10 gold)", "Any news?", "Nothing"]) do |i|
    case i
    when 0
      e.if_script("$game_party.gold >= 10", lambda { e.text("Ten gold for a bed. Come back when you have it.") }) do
        e.gold(-10)
        e.text("Up the hall, second door. Sleep well.")
        e.tint(-255, -255, -255, 0, 30)
        e.script("DF.rest_until((DF.cal.hour + 8) % 24)")
        e.tint(0, 0, 0, 0, 30)
        e.text("You wake rested. It is \\TIME.")
      end
    when 1
      e.script(<<-'RUBY'.gsub(/^ {8}/, "").chomp)
        df_say([
          "A ship went down off the point in that storm.\nYou'd be off it? Lucky soul.",
          "The guild hall's short on hands. The guildmaster\npays fair for honest work.",
          "Privateers used those sea caves, way back. Folk\nsay they left more than bats behind.",
          "The temple will patch you up for a donation.\nDon't haggle with the priest.",
          "Smith's got steel in this week. Iron's cheaper,\nbut there's things iron won't cut.",
        ].sample)
      RUBY
    end
  end
end
iadd.call(inn, "Patron (sailor)", "P", :char => "People3", :index => 4) do |e|
  e.text("Another one off the wreck? Drink up.", "The sea gave you back. Don't waste it.")
end
iadd.call(inn, "Traveler", "Q", :char => "People2", :index => 2) do |e|
  e.text("I'm bound inland come morning. The east road's", "no place to walk alone after dark.")
end
# Lady Brisienna — invisible until her letter is received (switch 21 ON).
bris = iadd.call(inn, "Lady Brisienna", "L", :priority => 0)
add_page(bris, :switch => 21, :char => "People1", :index => 7, :dir => 2) do |e|
  e.script("df_mq_talk(:brisienna)")
end

store = "Gothway General Store"
iadd.call(store, "Shopkeeper", "K", :char => "People1", :index => 3) do |e|
  e.text("Rope, oil, potions, a bit of everything.", "Have a look.")
  shop(e, [[:item, POTION]] +
          ["Iron Dagger", "Iron Staff", "Iron Bow"].map { |n| [:weapon, find_id.call(weapons, n)] } +
          ["Casual Clothes", "Apprentice's Robes", "Apprentice's Hood", "Leather Helm", "Leather Cuirass"].map { |n| [:armor, find_id.call(armors, n)] })
end

smithy = "Gothway Smithy"
iadd.call(smithy, "Blacksmith", "K", :char => "People5", :index => 4) do |e|
  e.text("Iron's honest. Steel's better.", "What do you need?")
  shop(e, ["Iron Shortsword", "Iron Longsword", "Iron Broadsword", "Iron Axe", "Iron Mace", "Iron Warhammer",
           "Steel Dagger", "Steel Shortsword", "Steel Longsword", "Steel Axe", "Steel Mace"].map { |n| [:weapon, find_id.call(weapons, n)] } +
          ["Chain Helm", "Chain Cuirass", "Iron Helm", "Iron Cuirass", "Iron Buckler", "Iron Round Shield", "Steel Buckler"].map { |n| [:armor, find_id.call(armors, n)] })
end

temple = "Gothway Temple of Arkay"
iadd.call(temple, "Priest of Arkay", "K", :char => "People1", :index => 6) do |e|
  e.text("Arkay keeps the cycle of birth and death.", "How may the temple help you?")
  e.choices(["Healing", "Donate 50 gold", "Joining the temple", "Leave"]) do |i|
    case i
    when 0
      e.if_script("DF.member?(#{TEMPLE})", lambda {
        e.if_script("$game_party.gold >= 20", lambda { e.text("Healing asks a donation of 20 gold.", "Come back when you can give it.") }) do
          e.gold(-20)
          e.se("Saint4")
          e.recover_all
          e.text("Warmth spreads through you. Your wounds close.")
        end
      }) do
        e.se("Saint4")
        e.recover_all
        e.text("For one of our own, no charge. Be well.")
      end
    when 1
      e.if_script("$game_party.gold >= 50", lambda { e.text("Give what you can, when you can.") }) do
        e.gold(-50)
        e.script("DF.change_rep(#{TEMPLE}, 2, true)")
        e.text("Arkay sees your gift. Thank you.")
      end
    when 2
      e.script("df_guildmaster(#{TEMPLE})")
    end
  end
end
iadd.call(temple, "Acolyte", "A", :char => "People2", :index => 6) do |e|
  e.text("Pray if you like. The dead are listening,", "or so the priest tells me.")
end

guild = "Gothway Fighters Guild"
iadd.call(guild, "Guildmaster", "G", :char => "Actor3", :index => 6) do |e|
  e.text("Guildmaster Brannoc Hale sizes you up.")
  e.script("df_contract_report(#{GUILD}) || df_guildmaster(#{GUILD})")
end
iadd.call(guild, "Guild member", "M", :char => "People4", :index => 4) do |e|
  e.text("Contracts come and go. Watch the board,", "and keep your blade oiled.")
end
iadd.call(guild, "Contract board", "N") do |e|
  e.script("df_contract_board(#{GUILD})")
end
iadd.call(guild, "Training post", "D", :char => "!Other1", :index => 0, :pattern => 0, :fix => true) do |e|
  e.text("A battered training post. Drill for two hours?")
  e.choices(["Drill", "Leave"]) do |i|
    next unless i == 0
    e.script("a = $game_party.leader\n" \
             "sk = DF::SkillConfig::NAMES[a.df_weapon_skill]\n" \
             "DF.tally(sk, a, 10)\n" \
             "DF.cal.advance(120)\n" \
             "df_say(\"You drill \#{sk} until your arms ache.\")")
  end
end

#--- contract places ------------------------------------------------------------------
# Losing a contract fight isn't the end: you wake in the temple.
tx, ty = exits["Gothway Temple of Arkay"]
wake_in_temple = lambda do |el|
  el.recover_all
  el.text("The world goes grey, then black.")
  el.text("You wake on a cot in the Temple of Arkay,", "bandaged. Someone carried you in.")
  el.transfer(interior_ids["Gothway Temple of Arkay"], tx, ty - 2, 8, 0)
end

# Store cellar: stairs down behind the counter (only with the contract), rats.
sx, sy = interior_maps[store][1][:pos]["D"]
ux, uy = interior_maps[CELLAR_NAME][1][:pos]["U"]
iadd.call(store, "Cellar stairs", "D", :priority => 0, :trigger => 1) do |e|
  e.if_script("DF.quest_state(#{CELLAR[0].inspect})", lambda {
    e.text("Stairs down to the cellar. The shopkeeper", "waves you off: \"Not down there. Not with what's",
           "been at the grain. I've sent to the guild.\"")
    e.route(-1, [[1]], true, true)
  }) do
    e.se("Move", 60)
    e.transfer(cellar_id, ux, uy + 1, 2, 0)
  end
end
iadd.call(CELLAR_NAME, "Stairs up", "U", :priority => 0, :trigger => 1) do |e|
  e.se("Move", 60)
  e.transfer(interior_ids[store], sx, sy + 1, 2, 0)
end
%w(A B C).each_with_index do |l, i|
  x, y = interior_maps[CELLAR_NAME][1][:pos][l]
  ievents[CELLAR_NAME] << contract_enemy(ievents[CELLAR_NAME].size + 1, "GG: Cellar rat #{i + 1}", x, y,
    :key => CELLAR[0], :switch => CELLAR[1], :troop => RAT_TROOP, :char => "Monster3", :index => 4,
    :wander => true, :lose => wake_in_temple)
end

# Orchard: outside the east gate. Road west back to town, road east (rewired to the
# overworld by make_overworld.rb), apple trees north of the road (the orc, A), field
# and an orchard hand south.
OW, OH = 40, 24
ogrid = Array.new(OH) { Array.new(OW, ".") }
ofill = lambda { |x0, y0, x1, y1, ch| (y0..y1).each { |y| (x0..x1).each { |x| ogrid[y][x] = ch } } }
ofill.call(0, 0, OW - 1, 1, "#"); ofill.call(0, OH - 2, OW - 1, OH - 1, "#")
ofill.call(0, 0, 1, OH - 1, "#"); ofill.call(OW - 2, 0, OW - 1, OH - 1, "#")
ofill.call(0, 11, OW - 1, 12, "=")                       # the east road
ofill.call(6, 15, 21, 19, "_")                           # field
[5, 9].each { |y| [4, 9, 14, 19, 24, 29, 33].each { |x| ogrid[y][x] = "o" } }   # apple trees (2x2)
[[6, 16], [8, 16], [10, 16], [12, 16], [6, 18], [8, 18], [10, 18], [16, 16], [18, 16], [20, 16], [16, 18], [18, 18], [20, 18]].each { |x, y| ogrid[y][x] = "p" }
ogrid[17][14] = "s"
[[24, 14], [25, 14]].each { |x, y| ogrid[y][x] = "b" }
[[26, 14]].each { |x, y| ogrid[y][x] = "c" }
[[30, 17], [3, 19], [35, 20], [27, 19]].each { |x, y| ogrid[y][x] = "j" }
[[23, 18], [32, 15], [5, 13], [36, 3]].each { |x, y| ogrid[y][x] = "f" }
[[3, 3], [36, 14]].each { |x, y| ogrid[y][x] = "u" }
OSPOTS = { "A" => [27, 7], "O" => [8, 13] }
OSPOTS.each { |l, (x, y)| ogrid[y][x] = l }
orchard = map_for(OW, OH, 2, "Ostler Orchard", "<outdoor> Built by tools/data/make_gothway.rb; rerun it instead of editing by hand.")
orchard.autoplay_bgm = true
orchard.bgm = RPG::BGM.new("Field1", 80, 100)
orchard.specify_battleback = true
orchard.battleback1_name, orchard.battleback2_name = "Grassland", "Grassland"
oplan = paint_plan(orchard, ogrid.map { |r| r.join }, :floors => { "." => [GRASS, :hedge], "=" => [[:auto, ROAD], :hedge], "_" => [FIELD, :hedge] },
                   :walls => { :hedge => HEDGE }, :decor => OUT_DECOR.merge("o" => [:big, 112, 113, 120, 121]))
orchard_events = []
oadd = lambda { |e| orchard_events << e; e }
[11, 12].each do |oy|
  oadd.call(make_event(orchard_events.size + 1, "GG: Orchard road west (to town)", 0, oy, :priority => 0, :trigger => 1) do |e|
    e.transfer(town_id, TW - 2, oy + 7, 4, 0)
  end)
  oadd.call(make_event(orchard_events.size + 1, "GG: Orchard road east", OW - 1, oy, :priority => 0, :trigger => 1) do |e|
    e.text("The road east winds off into the hills.")  # replaced by make_overworld.rb
    e.route(-1, [[2]], true, true)
  end)
end
%w(A).each_with_index do |l, i|
  x, y = OSPOTS[l]
  oadd.call(contract_enemy(orchard_events.size + 1, "GG: Orc", x, y,
    :key => ORCHARD[0], :switch => ORCHARD[1], :troop => ORC_TROOP, :char => "Monster1", :index => 2,
    :wander => true, :lose => wake_in_temple))
end
hx, hy = OSPOTS["O"]
oadd.call(npc_event(orchard_events.size + 1, "GG: Orchard hand", hx, hy, "People3", 6, []) do |e|
  e.if_script("DF.quest_done?(#{ORCHARD[0].inspect}) || DF.quest_stage(#{ORCHARD[0].inspect}) >= 1", lambda {
    e.text("Don't go in among the trees. There's an orc", "sleeping under them, big as a door.")
  }) { e.text("Picking again, thanks to the guild.", "Have an apple. Go on, take two.") }
end)
orchard.events = {}
orchard_events.each { |e| orchard.events[e.id] = e }

#--- checks -------------------------------------------------------------------------
problems = []
problems += check_plan(town, tplan, town_events, ARRIVAL[0, 2], [], []).map { |p| "town: #{p}" }
interiors.each do |name, d|
  m, ip = interior_maps[name]
  start = d[:entry] ? [ip[:pos][d[:entry]][0], ip[:pos][d[:entry]][1] + 1] : [ip[:pos]["X"][0], ip[:pos]["X"][1] - 1]
  pass = ievents[name].select { |e| e.pages.any? { |pg| pg.trigger == 2 } }.map { |e| [e.x, e.y] }
  problems += check_plan(m, ip, ievents[name], start, pass).map { |p| "#{name}: #{p}" }
end
problems += check_plan(orchard, oplan, orchard_events, [1, 11], orchard_events.select { |e| e.pages.any? { |pg| pg.trigger == 2 } }.map { |e| [e.x, e.y] }).map { |p| "orchard: #{p}" }
raise "checks failed:\n  " + problems.join("\n  ") unless problems.empty?

save_data(town, sprintf("Data/Map%03d.rvdata2", town_id))
interiors.each_key do |name|
  m = interior_maps[name][0]
  m.events = {}
  ievents[name].each { |e| m.events[e.id] = e }
  save_data(m, sprintf("Data/Map%03d.rvdata2", interior_ids[name]))
end
save_data(orchard, sprintf("Data/Map%03d.rvdata2", orchard_id))
L.log("town: map #{town_id} #{TW}x#{TH}, #{town_events.size} events")
interiors.each_key { |n| L.log("  #{n}: map #{interior_ids[n]}, #{ievents[n].size} events" + (exits[n] ? ", enter at #{exits[n][0]},#{exits[n][1] - 1}" : "")) }
L.log("  #{ORCHARD_NAME}: map #{orchard_id}, #{orchard_events.size} events; troops rat #{RAT_TROOP}, orc #{ORC_TROOP}")
L.log("arrival from the hold: #{ARRIVAL.inspect}")
hx = hold_exit.pages[0].list.find { |c| c.code == 201 }
L.log(hx && hx.parameters[1] == town_id && hx.parameters[2, 2] == ARRIVAL[0, 2] ? "hold exit leads to the arrival spot" :
      "WARNING: the hold's exit doesn't lead to #{ARRIVAL.inspect}; set TOWN_SPOT in make_privateers_hold.rb and rerun it")
L.log("now rerun tools/data/make_test_room.rb (dev crystal in the inn)")
