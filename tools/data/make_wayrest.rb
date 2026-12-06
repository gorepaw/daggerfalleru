# Builds Wayrest City: the city map (hedge-walled, castle at the north end,
# market, three shops) and five interiors (Castle Wayrest Great Hall,
# Castle Queen's Chamber, Wayrest Inn, Wayrest General Store, Wayrest Smithy),
# with court NPCs (Eadwyre, Barenziah, Morgiah, Woodborne) wired to the
# main quest state machine.
# Rerunnable: rebuilds all maps. Editor must be closed.
#   bash tools/datatool.sh tools/data/make_wayrest.rb

eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")
L = DF::DataTool
CITY_NAME = "Wayrest City"
ARRIVAL   = [25, 34, 8]             # inside south gate, facing up

infos = load_data("Data/MapInfos.rvdata2")
city_id = infos.keys.find { |k| infos[k].name == CITY_NAME }
unless city_id
  city_id = infos.keys.max + 1
  info = RPG::MapInfo.new
  info.name = CITY_NAME
  info.order = infos.values.map { |i| i.order }.max + 1
  infos[city_id] = info
end

INTERIORS = ["Castle Wayrest", "Castle Queen's Chamber",
             "Wayrest Inn", "Wayrest General Store", "Wayrest Smithy",
             "Wayrest Dark Brotherhood", "Wayrest Temple of Mara", "Wayrest Knights of the Rose"]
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
  infos[id].parent_id = city_id
  interior_ids[name] = id
end
infos[interior_ids["Castle Queen's Chamber"]].parent_id = interior_ids["Castle Wayrest"]

backup_once(["Data/MapInfos.rvdata2"] +
  ([city_id] + interior_ids.values).map { |i| sprintf("Data/Map%03d.rvdata2", i) },
  "before-wayrest")
save_data(infos, "Data/MapInfos.rvdata2")

items   = load_data("Data/Items.rvdata2")
weapons = load_data("Data/Weapons.rvdata2")
armors  = load_data("Data/Armors.rvdata2")
find_id = lambda { |list, name| (1...list.size).find { |k| list[k] && list[k].name == name } or raise "no #{name}" }
POTION  = find_id.call(items, "Potion of Minor Health")

ow_id = infos.keys.find { |k| infos[k].name == "WorldMap2" } or raise "no overworld"
WAYREST_OW = [45, 55]

#--- shared event helpers -------------------------------------------------------
def door_event(id, name, x, y, to, opts = {})
  make_event(id, name, x, y, :char => opts[:char] || "!Door1", :index => opts[:index] || 0, :pattern => 0,
             :walk => false, :trigger => 1) do |e|
    unless to
      if opts[:region]
        e.script("df_breakin(#{opts[:region]}, :difficulty => #{opts[:difficulty] || 30})")
      else
        e.text(opts[:locked] || "The door is locked.")
      end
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

def npc_event(id, name, x, y, char, index, lines, opts = {})
  make_event(id, name, x, y, :char => char, :index => index, :dir => opts[:dir] || 2,
             :move => opts[:wander] ? 1 : 0, :freq => 2) do |e|
    lines.each { |box| e.text(*box) }
    yield e if block_given?
  end
end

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

#=============================================================================
# Interiors (tileset 3: Inside_A2/A4/A5/B/C)
#=============================================================================
WOOD_FLOOR  = a5_id(16)
STONE_FLOOR = a5_id(20)
RUG         = 18
TABLE       = 23
IN_WALLS = { :wood => [96, 104, 2], :stone => [80, 88, 2] }
IN_DECOR = {
  "t" => [:auto1, TABLE], "s" => 104, "b" => 209, "c" => 224,
  "m" => [:tall, 80, 88], "h" => [:tall, 65, 73], "j" => [:tall, 64, 72],
  "k" => [:tall, 68, 76], "l" => [:tall, 69, 77], "f" => c_id(85),
  "a" => c_id(160), "q" => c_id(162), "w" => c_id(144),
  "r" => [:wide, c_id(148), c_id(149)], "u" => c_id(150),
  "v" => [:tall, c_id(174), c_id(182)], "g" => [:tall, c_id(169), c_id(177)],
  "p" => [:tall, c_id(188), c_id(196)], "d" => c_id(192), "e" => c_id(193),
  "x" => [:tall, 226, 234],
}

interiors = {}

# Castle Wayrest Great Hall — Eadwyre on throne, Morgiah near throne,
# Woodborne to the side.  Passage D leads to Queen's Chamber.
interiors["Castle Wayrest"] = {
  :walls => :stone,
  :floors => { "." => [STONE_FLOOR, :stone], "," => [[:auto, RUG], :stone] },
  :display => "Castle Wayrest",
  :plan => [
    "####################",
    "####################",
    "####################",
    "#p...........p.T...#",
    "#....E...M.........#",
    "#p.......,.....p...#",
    "#........,.........#",
    "#..ttt...,..ttt....#",
    "#........,.........#",
    "#..ttt...,..ttt..S.#",
    "#........,.....W...#",
    "#R.......,...D...Y.#",
    "########X###########",
  ] }

# Queen's Chamber — Barenziah receives visitors privately.
interiors["Castle Queen's Chamber"] = {
  :walls => :stone,
  :floors => { "." => [STONE_FLOOR, :stone] },
  :display => "Queen's Chamber",
  :plan => [
    "####################",
    "####################",
    "####################",
    "#.h..k.........l.h.#",
    "#...m..m...........#",
    "#........B.........#",
    "#..................#",
    "#.....f........f...#",
    "#..................#",
    "#f.................#",
    "########X###########",
  ] }

interiors["Wayrest Inn"] = {
  :walls => :wood,
  :floors => { "." => [WOOD_FLOOR, :wood] },
  :display => "The Silver Goblet",
  :plan => [
    "####################",
    "####################",
    "####################",
    "#.....K.....#....hh#",
    "#..tttttt...#.m..m.#",
    "#...................#",
    "#.stt..stt..#......#",
    "#..tt...tt..#.m..m.#",
    "#...........#......#",
    "#f..P.....Q.#.....c#",
    "#...................#",
    "#####X##############",
  ] }

interiors["Wayrest General Store"] = {
  :walls => :wood,
  :floors => { "." => [WOOD_FLOOR, :wood] },
  :display => "Wayrest General Store",
  :plan => [
    "    ############    ",
    "    ############    ",
    "    ############    ",
    "    #hjhk...lhj#    ",
    "    #..K.......#    ",
    "    #.tttt...xx#    ",
    "    #..........#    ",
    "    #f.......bb#    ",
    "    #..........#    ",
    "    #####X######    ",
  ] }

interiors["Wayrest Smithy"] = {
  :walls => :stone,
  :floors => { "." => [STONE_FLOOR, :stone] },
  :display => "Wayrest Smithy",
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

interiors["Wayrest Dark Brotherhood"] = {
  :walls => :stone,
  :floors => { "." => [STONE_FLOOR, :stone] },
  :display => "Sanctuary",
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
  ],
}

interiors["Wayrest Temple of Mara"] = {
  :walls => :stone,
  :floors => { "." => [STONE_FLOOR, :stone], "," => [[:auto, RUG], :stone] },
  :display => "Temple of Mara",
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
  ],
}

interiors["Wayrest Knights of the Rose"] = {
  :walls => :stone,
  :floors => { "." => [STONE_FLOOR, :stone] },
  :display => "Knights of the Rose",
  :plan => [
    "####################",
    "####################",
    "####################",
    "#x.....N..G.......w#",
    "#b.................b#",
    "#..tt..........D...#",
    "#.stts.............#",
    "#..tt.....M........#",
    "#..................#",
    "#b.................#",
    "#..................#",
    "#########X##########",
  ],
}

WALL_HUNG = {
  "Castle Wayrest" => [[8, 2, 35], [9, 2, 35], [4, 2, 162], [15, 2, 193]],
  "Wayrest Inn" => [[3, 2, 166], [9, 2, 160]],
  "Wayrest Smithy" => [[6, 2, 193]],
  "Wayrest Dark Brotherhood" => [[4, 2, 192], [15, 2, 193]],
  "Wayrest Temple of Mara" => [[8, 2, 35], [9, 2, 35]],
  "Wayrest Knights of the Rose" => [[7, 2, 162], [3, 2, 192], [4, 2, 193], [14, 2, 193], [15, 2, 192]],
}

#=============================================================================
# City exterior (tileset 2: Outside_A1-A5/B/C)
#=============================================================================
CW, CH = 64, 40
GRASS  = a5_id(16)
ROAD   = 18
COBBLE = 19
HEDGE  = [86, 94, 1]
OUT_DECOR = {
  "t" => [:tall, 93, 101], "f" => 96, "k" => 97, "y" => 98,
  "o" => 75, "b" => 77, "c" => 116, "w" => 106, "u" => 92, "j" => 102,
  "g" => 118, "i" => 126, "e" => 119,
  "p" => 108, "s" => 104, "n" => 73,
}
grid = Array.new(CH) { Array.new(CW, ".") }
fill = lambda { |x0, y0, x1, y1, ch| (y0..y1).each { |y| (x0..x1).each { |x| grid[y][x] = ch } } }

# Hedge walls (2 thick)
fill.call(3, 3, CW - 4, 4, "#"); fill.call(3, 35, CW - 4, 36, "#")
fill.call(3, 3, 4, 36, "#"); fill.call(CW - 5, 3, CW - 4, 36, "#")
# Roads (south gate: N-S road punches through the bottom hedge)
fill.call(5, 19, CW - 6, 20, "=")
fill.call(24, 11, 25, CH - 1, "=")
# Market square
fill.call(20, 16, 29, 23, ":")

BUILDINGS = [
  ["Castle Wayrest",           17, 5,  16, 4, 2, 68, 76, 7,  nil, { :char => "!Door2" }],
  ["Wayrest Inn",               7, 24,  9, 3, 2, 64, 72, 4,   6, {}],
  ["Wayrest General Store",    35, 8,   6, 3, 2, 67, 73, 2,   4, { :hours => :default }],
  ["Wayrest Smithy",           35, 24,  7, 3, 2, 54, 58, 3,   2, { :hours => :default }],
  ["Guard Barracks",            7, 8,   7, 3, 2, 51, 59, 3,  nil, { :locked => "The barracks is closed to civilians." }],
  ["House (Windel)",           38, 14,  5, 3, 2, 48, 56, 2,  nil, { :region => 526 }],
  ["Wayrest Dark Brotherhood",    46, 6,  6, 3, 2, 48, 56, 2,  nil, {}],
  ["Wayrest Knights of the Rose", 53, 6,  6, 3, 2, 54, 58, 3,  nil, {}],
  ["Wayrest Temple of Mara",      49, 24, 8, 3, 2, 68, 76, 4,  nil, {}],
]
BUILDINGS.each do |name, x, y, w, rh, wh, *_|
  fill.call(x, y, x + w - 1, y + rh + wh - 1, " ")
end
BUILDINGS.each do |name, x, y, w, rh, wh, rk, wk, ddx, *_|
  dx, dy = x + ddx, y + rh + wh
  ys = dy < 19 ? (dy..18) : (21..dy)
  ys.each { |yy| grid[yy][dx] = "=" if grid[yy][dx] == "." }
end

# Decor (all inside the city walls)
[[6, 6], [6, 14], [16, 14], [43, 14], [43, 25], [6, 32], [15, 32], [34, 32],
 [16, 7], [34, 14], [16, 30], [43, 30]].each { |x, y| grid[y][x] = "t" }
[[7, 14], [8, 14], [35, 14], [36, 14], [35, 30], [36, 30]].each { |x, y| grid[y][x] = "f" }
[[12, 14], [32, 14]].each { |x, y| grid[y][x] = "k" }
[[21, 25], [28, 25]].each { |x, y| grid[y][x] = "b" }
[[22, 25], [29, 25]].each { |x, y| grid[y][x] = "c" }
[[19, 18], [30, 18]].each { |x, y| grid[y][x] = "w" }

SPOTS = {
  "G" => [23, 34], "H" => [26, 34],
  "V" => [22, 18], "W" => [27, 21],
  "C" => [15, 15], "B" => [36, 30],
  "N" => [21, 17],
}
SPOTS.each { |l, (x, y)| grid[y][x] = l }

city = map_for(CW, CH, 2, CITY_NAME, "<outdoor> Built by tools/data/make_wayrest.rb; rerun it instead of editing by hand.")
city.autoplay_bgm = true
city.bgm = RPG::BGM.new("Town1", 90, 100)
cplan = paint_plan(city, grid.map { |r| r.join },
  :floors => { "." => [GRASS, :hedge], "=" => [[:auto, ROAD], :hedge], ":" => [[:auto, COBBLE], :hedge] },
  :walls => { :hedge => HEDGE }, :decor => OUT_DECOR, :blank => " ")

doors = {}
BUILDINGS.each do |name, x, y, w, rh, wh, rk, wk, ddx, sign, dopts|
  part = lambda { |xx, yy| xx >= x && xx < x + w && yy >= y && yy < y + rh + wh ? (yy < y + rh ? :roof : :wall) : nil }
  (y...(y + rh + wh)).each do |yy|
    (x...(x + w)).each do |xx|
      pt = part.call(xx, yy)
      same = lambda { |dx, dy| part.call(xx + dx, yy + dy) == pt }
      city.data[xx, yy, 0] = autotile_id(pt == :roof ? rk : wk, wall_shape(same))
      city.data[xx, yy, 1] = 0
      city.data[xx, yy, 2] = 0
    end
  end
  wall_y = y + rh
  (x...(x + w)).each do |xx|
    next if (xx - (x + ddx)).abs < 2 || xx == x || xx == x + w - 1
    city.data[xx, wall_y, 2] = xx.even? ? 33 : 34
  end
  city.data[x + ddx + 1, wall_y, 2] = sign if sign
  city.data[x + w - 2, y, 2] = 64 if rh >= 3 && name !~ /Castle/
  doors[name] = [x + ddx, y + rh + wh - 1, dopts]
end

#--- interiors: paint, then events ---------------------------------------------
interior_maps = {}
exits = {}
interiors.each do |name, d|
  plan_rows = d[:plan]
  h = [plan_rows.size + 1, 13].max
  m = map_for(20, h, 3, d[:display], "Built by tools/data/make_wayrest.rb; rerun it instead of editing by hand.")
  floors = d[:floors].merge("X" => [d[:floors]["."][0], d[:walls]])
  ip = paint_plan(m, plan_rows + [" " * 20] * (h - plan_rows.size),
                  :floors => floors, :walls => { d[:walls] => IN_WALLS[d[:walls]] },
                  :decor => IN_DECOR, :blank => " ")
  (WALL_HUNG[name] || []).each { |x, y, t| m.data[x, y, 2] = t }
  interior_maps[name] = [m, ip]
  exits[name] = ip[:pos]["X"]
end

#--- city exterior events -------------------------------------------------------
city_events = []
add_city = lambda { |e| city_events << e; e }

BUILDINGS.each do |name, x, y, w, rh, wh, rk, wk, ddx, sign, dopts|
  dx, dy, opts = doors[name]
  if interior_ids[name] && exits[name]
    to = [interior_ids[name], exits[name][0], exits[name][1] - 1, 8]
  else
    to = nil
  end
  add_city.call(door_event(city_events.size + 1, "WR: Door: #{name}", dx, dy, to, opts))
end

# South gate exits (transfer to overworld)
[24, 25].each do |gx|
  add_city.call(make_event(city_events.size + 1, "WR: South gate", gx, CH - 1, :priority => 0, :trigger => 1) do |e|
    e.text("The road leads south from the city gates.")
    e.choices(["Leave the city", "Stay"]) do |i|
      next unless i == 0
      e.se("Open1")
      # Patched by make_overworld.rb
      e.script("$game_temp.reserve_common_event(0)")
    end
  end)
end

say = lambda do |name, l, char, idx, lines, opts = {}, &blk|
  x, y = SPOTS[l]
  add_city.call(npc_event(city_events.size + 1, "WR: #{name}", x, y, char, idx, lines, opts, &blk))
end
say.call("Guard (south gate)", "G", "People4", 6, []) do |e|
  e.script(%q{df_watch(526, :line => "Halt! This is Wayrest, seat of King\nEadwyre and Queen Barenziah. Mind yourself.")})
end
say.call("Guard (south gate)", "H", "People4", 7, []) do |e|
  e.script(%q{df_watch(526, :line => "The castle's at the end of the north road.\nThe king holds audience in the great hall.")})
end
say.call("Market vendor", "V", "People6", 3,
  [["Fine silks and spices! Wayrest has the best", "trade in all of High Rock!"]])
say.call("Merchant", "W", "People3", 5,
  [["Since Barenziah came to court, Wayrest has", "grown prosperous. Long may she reign."]]) do |e|
  e.script("df_pickpocket(526)")
end
say.call("Citizen", "C", "People2", 2,
  [["Wayrest was always the richest city in the Bay.", "Even the war couldn't change that."]], :wander => true)
say.call("Citizen", "B", "People3", 7,
  [["Lord Woodborne is a powerful noble. He has the", "king's ear, they say."]], :wander => true)

nx, ny = SPOTS["N"]
add_city.call(make_event(city_events.size + 1, "WR: Crier", nx, ny, :char => "People5", :index => 4, :dir => 2) do |e|
  e.script(<<-'RUBY'.gsub(/^ {4}/, "").chomp)
    df_topics("OW: Wayrest City",
      :greeting => "The crier pauses his round for you.",
      :rumors => [
        "Hear ye! King Eadwyre and Queen Barenziah\nhold court in Castle Wayrest!",
        "Hear ye! Princess Morgiah seeks a suitable\nmatch. The court is buzzing with rumour.",
        "Hear ye! Trade with Sentinel has resumed.\nThe harbours are busy once more!",
        "Hear ye! Lord Woodborne hosts a banquet\nfor the nobles this Sundas!",
      ])
  RUBY
end)

city.events = {}
city_events.each { |e| city.events[e.id] = e }

#--- interior events -----------------------------------------------------------
ievents = Hash.new { |h, k| h[k] = [] }
iadd = lambda do |name, label, letter, opts = {}, &blk|
  raise "#{name}: no #{letter}" unless interior_maps[name][1][:pos][letter]
  x, y = interior_maps[name][1][:pos][letter]
  e = make_event(ievents[name].size + 1, "WR: #{label}", x, y, opts, &blk)
  ievents[name] << e
  e
end

# Standard exits (interiors with an exterior door)
INTERIORS.each do |name|
  next if name == "Castle Queen's Chamber"
  next unless doors[name]
  dx, dy = doors[name][0], doors[name][1]
  iadd.call(name, "Exit", "X", :priority => 0, :trigger => 1) do |e|
    e.se("Move", 60)
    e.transfer(city_id, dx, dy + 1, 2, 0)
  end
end

# Queen's Chamber exit goes back to the castle above the passage door
cdx, cdy = interior_maps["Castle Wayrest"][1][:pos]["D"]
iadd.call("Castle Queen's Chamber", "Exit", "X", :priority => 0, :trigger => 1) do |e|
  e.se("Move", 60)
  e.transfer(interior_ids["Castle Wayrest"], cdx, cdy - 1, 8, 0)
end

#--- Castle Wayrest events ---
castle = "Castle Wayrest"
iadd.call(castle, "King Eadwyre", "E", :char => "Actor1", :index => 2, :dir => 2) do |e|
  e.text("I am Eadwyre, King of Wayrest. These are", "troubled times, friend.")
  e.if_script("DF::MainQuest.past?(:brisienna_met)", lambda {
    e.text("If you have no business at court, I suggest", "you enjoy our fine city and move along.")
  }) do
    e.text("My queen may have business for you. She", "keeps her chamber through the east passage.")
  end
end

iadd.call(castle, "Princess Morgiah", "M", :char => "People1", :index => 5, :dir => 2) do |e|
  e.script("df_mq_talk(:morgiah)")
end

iadd.call(castle, "Treasury door", "T", :char => "!Door1", :index => 0, :pattern => 0, :walk => false) do |e|
  e.text("A heavy iron door, locked fast.", "The treasury of Castle Wayrest.")
end

qx, qy = exits["Castle Queen's Chamber"]
iadd.call(castle, "Passage", "D", :char => "!Door1", :index => 0, :pattern => 0, :walk => false) do |e|
  e.se("Open1")
  e.route(0, [[17], [15, [3]], [18], [15, [3]], [19], [15, [3]]])
  e.transfer(interior_ids["Castle Queen's Chamber"], qx, qy - 1, 8, 0)
end

iadd.call(castle, "Lord Woodborne", "W", :char => "Actor3", :index => 0, :dir => 8) do |e|
  e.script("df_mq_talk(:woodborne)")
end

iadd.call(castle, "Guard (left)", "R", :char => "People4", :index => 6, :dir => 6) do |e|
  e.text("No weapons drawn in the great hall.")
end
iadd.call(castle, "Guard (right)", "Y", :char => "People4", :index => 7, :dir => 4) do |e|
  e.text("Move along. The king's business is not", "your entertainment.")
end
iadd.call(castle, "Servant", "S", :char => "People2", :index => 6, :dir => 4) do |e|
  e.text("Queen Barenziah keeps her chamber through", "the passage on the east wall.")
end

#--- Castle Queen's Chamber ---
iadd.call("Castle Queen's Chamber", "Barenziah", "B", :char => "People1", :index => 7, :dir => 2) do |e|
  e.script("df_mq_talk(:barenziah)")
end

#--- Wayrest Inn ---
inn = "Wayrest Inn"
iadd.call(inn, "Innkeeper", "K", :char => "People2", :index => 4) do |e|
  e.text("Welcome to the Silver Goblet.", "Best wine in Wayrest. What'll it be?")
  e.choices(["Rent a room (25 gold)", "Any news?", "Nothing"]) do |i|
    case i
    when 0
      e.if_script("$game_party.gold >= 25", lambda { e.text("Twenty-five gold for a room. Come back when you have it.") }) do
        e.gold(-25)
        e.text("Up the hall, first door on the left. Sleep well.")
        e.tint(-255, -255, -255, 0, 30)
        e.script("DF.rest_until((DF.cal.hour + 8) % 24)")
        e.tint(0, 0, 0, 0, 30)
        e.text("You wake rested. It is \\TIME.")
      end
    when 1
      e.script(<<-'RUBY'.gsub(/^ {8}/, "").chomp)
        df_say([
          "King Eadwyre married Barenziah a few years\nback. She was queen of Morrowind once, you know.",
          "Princess Morgiah is an odd one. Always scheming\nwith letters and messengers.",
          "Lord Woodborne has the ear of the king.\nSome say he's too ambitious for a minor noble.",
          "Wayrest controls the trade routes through the\nBight. That's where the money comes from.",
          "Be careful on the roads. Bandits between here\nand Daggerfall have grown bold lately.",
        ].sample)
      RUBY
    end
  end
end
iadd.call(inn, "Patron (noble)", "P", :char => "People3", :index => 4) do |e|
  e.text("Wayrest wine is the finest in High Rock.", "Don't let Daggerfall tell you otherwise.")
end
iadd.call(inn, "Traveler", "Q", :char => "People2", :index => 2) do |e|
  e.text("I've come from Sentinel. Long journey across", "the Bay, but the trade is worth it.")
end

#--- Wayrest General Store ---
store = "Wayrest General Store"
iadd.call(store, "Shopkeeper", "K", :char => "People1", :index => 3) do |e|
  e.text("Welcome. We carry a bit of everything.", "Have a look around.")
  shop(e, [[:item, POTION]] +
          ["Iron Dagger", "Iron Staff", "Iron Bow"].map { |n| [:weapon, find_id.call(weapons, n)] } +
          ["Casual Clothes", "Apprentice's Robes", "Apprentice's Hood", "Leather Helm", "Leather Cuirass"].map { |n| [:armor, find_id.call(armors, n)] })
end

#--- Wayrest Smithy ---
smithy = "Wayrest Smithy"
iadd.call(smithy, "Blacksmith", "K", :char => "People5", :index => 4) do |e|
  e.text("Steel and iron, forged right here.", "What catches your eye?")
  shop(e, ["Iron Shortsword", "Iron Longsword", "Iron Broadsword", "Iron Axe", "Iron Mace", "Iron Warhammer",
           "Steel Dagger", "Steel Shortsword", "Steel Longsword", "Steel Axe", "Steel Mace"].map { |n| [:weapon, find_id.call(weapons, n)] } +
          ["Chain Helm", "Chain Curiass", "Iron Helm", "Iron Cuirass", "Iron Buckler", "Iron Round Shield", "Steel Buckler"].map { |n| [:armor, find_id.call(armors, n)] })
end

#--- Wayrest Dark Brotherhood ---
brotherhood = "Wayrest Dark Brotherhood"
iadd.call(brotherhood, "The Speaker", "G", :char => "Actor1", :index => 7, :dir => 2) do |e|
  e.text("A hooded figure speaks without turning.", "\"The Night Mother sends you. Sit. Listen.\"")
  e.script("df_contract_report(108) || df_guildmaster(108)")
end
iadd.call(brotherhood, "Sanctuary assassin", "M", :char => "People4", :index => 5, :dir => 2) do |e|
  e.text("We do not murder. We fulfill contracts.", "The Night Mother hears every prayer for death.")
end
iadd.call(brotherhood, "Contract wall", "N") do |e|
  e.script("df_contract_board(108)")
end
iadd.call(brotherhood, "Practice dummy", "D", :char => "!Other1", :index => 0, :pattern => 0, :fix => true) do |e|
  e.text("A straw dummy, worn where the blade goes in.", "Practice the killing blow for two hours?")
  e.choices(["Practice", "Leave"]) do |i|
    next unless i == 0
    e.script("a = $game_party.leader\n" \
             "DF.tally(\"Backstabbing\", a, 10)\n" \
             "DF.cal.advance(120)\n" \
             "df_say(\"You practice the quiet work until dusk.\")")
  end
end

#--- Wayrest Temple of Mara ---
temple = "Wayrest Temple of Mara"
iadd.call(temple, "Priestess of Mara", "K", :char => "People1", :index => 6) do |e|
  e.text("Mara is the mother, goddess of love and", "compassion. How may the temple help you?")
  e.choices(["Healing", "Donate 50 gold", "Joining the temple", "Leave"]) do |i|
    case i
    when 0
      e.if_script("DF.member?(24)", lambda {
        e.if_script("$game_party.gold >= 20", lambda { e.text("Healing asks a donation of 20 gold.", "Come back when you can give it.") }) do
          e.gold(-20)
          e.se("Saint4")
          e.recover_all
          e.text("Mara's warmth closes your wounds.")
        end
      }) do
        e.se("Saint4")
        e.recover_all
        e.text("For one of our own, no charge. Go in love.")
      end
    when 1
      e.if_script("$game_party.gold >= 50", lambda { e.text("Give what you can, when you can.") }) do
        e.gold(-50)
        e.script("DF.change_rep(24, 2, true)")
        e.text("Mara blesses a loving gift. Thank you.")
      end
    when 2
      e.script("df_guildmaster(24)")
    end
  end
end
iadd.call(temple, "Acolyte", "A", :char => "People2", :index => 6) do |e|
  e.text("We bless marriages and tend the grieving.", "Mara's door is open to all who come in love.")
end

#--- Wayrest Knights of the Rose ---
knights = "Wayrest Knights of the Rose"
iadd.call(knights, "Knight Commander", "G", :char => "Actor3", :index => 6, :dir => 2) do |e|
  e.text("Knight Commander Elspeth, in rose-chased mail,", "inclines her head. \"Honor before all, ser.\"")
  e.script("df_contract_report(409) || df_guildmaster(409)")
end
iadd.call(knights, "Knight of the Rose", "M", :char => "People4", :index => 2, :dir => 2) do |e|
  e.text("We serve Wayrest and the code of chivalry.", "Earn your spurs on the board, then wear the rose.")
end
iadd.call(knights, "Duty board", "N") do |e|
  e.script("df_contract_board(409)")
end
iadd.call(knights, "Training yard", "D", :char => "!Other1", :index => 0, :pattern => 0, :fix => true) do |e|
  e.text("A pell and a rack of practice blades.", "Drill the long blade for two hours?")
  e.choices(["Drill", "Leave"]) do |i|
    next unless i == 0
    e.script("a = $game_party.leader\n" \
             "DF.tally(\"Long Blade\", a, 10)\n" \
             "DF.cal.advance(120)\n" \
             "df_say(\"You drill the forms until your arms ache.\")")
  end
end

#--- checks ---------------------------------------------------------------------
problems = []
problems += check_plan(city, cplan, city_events, ARRIVAL[0, 2], [], []).map { |p| "city: #{p}" }
interiors.each do |name, d|
  m, ip = interior_maps[name]
  start = [ip[:pos]["X"][0], ip[:pos]["X"][1] - 1]
  pass = ievents[name].select { |e| e.pages.any? { |pg| pg.trigger == 2 } }.map { |e| [e.x, e.y] }
  problems += check_plan(m, ip, ievents[name], start, pass).map { |p| "#{name}: #{p}" }
end
raise "checks failed:\n  " + problems.join("\n  ") unless problems.empty?

#--- save -----------------------------------------------------------------------
save_data(city, sprintf("Data/Map%03d.rvdata2", city_id))
interiors.each_key do |name|
  m = interior_maps[name][0]
  m.events = {}
  ievents[name].each { |e| m.events[e.id] = e }
  save_data(m, sprintf("Data/Map%03d.rvdata2", interior_ids[name]))
end

L.log("city: map #{city_id} #{CW}x#{CH}, #{city_events.size} events")
interiors.each_key { |n| L.log("  #{n}: map #{interior_ids[n]}, #{ievents[n].size} events" + (exits[n] ? ", enter at #{exits[n][0]},#{exits[n][1] - 1}" : "")) }
L.log("arrival from overworld: #{ARRIVAL.inspect}")
