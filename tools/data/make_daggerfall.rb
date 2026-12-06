# Builds Daggerfall City: the city map (hedge-walled, castle at the north end,
# market square, three shops) and five interiors (Castle Daggerfall Great Hall,
# Castle Queen's Quarters, inn, general store, smithy), with court NPCs
# (Gothryd, Aubk-i, Mynisera) wired to the main quest state machine.
# Rerunnable: rebuilds all maps. Editor must be closed.
#   bash tools/datatool.sh tools/data/make_daggerfall.rb

eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")
L = DF::DataTool
CITY_NAME = "Daggerfall City"
ARRIVAL   = [30, 34, 8]             # inside south gate, facing up

infos = load_data("Data/MapInfos.rvdata2")
city_id = infos.keys.find { |k| infos[k].name == CITY_NAME }
unless city_id
  city_id = infos.keys.max + 1
  info = RPG::MapInfo.new
  info.name = CITY_NAME
  info.order = infos.values.map { |i| i.order }.max + 1
  infos[city_id] = info
end

INTERIORS = ["Castle Daggerfall", "Castle Queen's Quarters",
             "Daggerfall Inn", "Daggerfall General Store", "Daggerfall Smithy",
             "Daggerfall Mages Guild",
             "Daggerfall Temple of Kynareth", "Daggerfall Knights of the Dragon"]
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
infos[interior_ids["Castle Queen's Quarters"]].parent_id = interior_ids["Castle Daggerfall"]

backup_once(["Data/MapInfos.rvdata2"] +
  ([city_id] + interior_ids.values).map { |i| sprintf("Data/Map%03d.rvdata2", i) },
  "before-daggerfall")
save_data(infos, "Data/MapInfos.rvdata2")

items   = load_data("Data/Items.rvdata2")
weapons = load_data("Data/Weapons.rvdata2")
armors  = load_data("Data/Armors.rvdata2")
find_id = lambda { |list, name| (1...list.size).find { |k| list[k] && list[k].name == name } or raise "no #{name}" }

ow_id = infos.keys.find { |k| infos[k].name == "WorldMap2" } or raise "no overworld"
DAGGER_OW = [30, 44]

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

interiors["Castle Daggerfall"] = {
  :walls => :stone,
  :floors => { "." => [STONE_FLOOR, :stone], "," => [[:auto, RUG], :stone] },
  :display => "Castle Daggerfall",
  :plan => [
    "####################",
    "####################",
    "####################",
    "#p....de.......p.T.#",
    "#....G...A.........#",
    "#p.......,.....p...#",
    "#........,.........#",
    "#..ttt...,..ttt....#",
    "#........,.........#",
    "#..ttt...,..ttt..S.#",
    "#........,.........#",
    "#R.......,...D...Y.#",
    "########X###########",
  ] }

interiors["Castle Queen's Quarters"] = {
  :walls => :stone,
  :floors => { "." => [STONE_FLOOR, :stone] },
  :display => "Queen's Quarters",
  :plan => [
    "####################",
    "####################",
    "####################",
    "#.h..k.........l.h.#",
    "#...m..m...........#",
    "#........M.........#",
    "#..................#",
    "#.....f........f...#",
    "#..................#",
    "#f.................#",
    "########X###########",
  ] }

interiors["Daggerfall Inn"] = {
  :walls => :wood,
  :floors => { "." => [WOOD_FLOOR, :wood] },
  :display => "The King's Rest",
  :plan => [
    "####################",
    "####################",
    "####################",
    "#b....K.....#....hh#",
    "#..tttttt...#.m..m.#",
    "#...................#",
    "#.stt..stt..#......#",
    "#..tt...tt..#.m..m.#",
    "#...........#.U.B..#",
    "#f..P.....Q.#.....c#",
    "#...................#",
    "#####X##############",
  ] }

interiors["Daggerfall General Store"] = {
  :walls => :wood,
  :floors => { "." => [WOOD_FLOOR, :wood] },
  :display => "Daggerfall General Store",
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

interiors["Daggerfall Smithy"] = {
  :walls => :stone,
  :floors => { "." => [STONE_FLOOR, :stone] },
  :display => "Daggerfall Smithy",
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

interiors["Daggerfall Mages Guild"] = {
  :walls => :stone,
  :floors => { "." => [STONE_FLOOR, :stone], "," => [[:auto, RUG], :stone] },
  :display => "Mages Guild",
  :plan => [
    "####################",
    "####################",
    "####################",
    "#....N.....G.......#",
    "#bb..............bb#",
    "#..tt.........S....#",
    "#..tt.........,....#",
    "#.........M........#",
    "#.........,........#",
    "#bb..............bb#",
    "#..................#",
    "#########X##########",
  ] }

interiors["Daggerfall Temple of Kynareth"] = {
  :walls => :stone,
  :floors => { "." => [STONE_FLOOR, :stone], "," => [[:auto, RUG], :stone] },
  :display => "Temple of Kynareth",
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

interiors["Daggerfall Knights of the Dragon"] = {
  :walls => :stone,
  :floors => { "." => [STONE_FLOOR, :stone] },
  :display => "Knights of the Dragon",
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
  "Castle Daggerfall" => [[8, 2, 35], [9, 2, 35], [4, 2, 162], [15, 2, 193]],
  "Daggerfall Inn" => [[3, 2, 166], [9, 2, 160]],
  "Daggerfall Smithy" => [[6, 2, 193]],
  "Daggerfall Mages Guild" => [[5, 2, 162], [12, 2, 35], [13, 2, 35]],
  "Daggerfall Temple of Kynareth" => [[8, 2, 35], [9, 2, 35]],
  "Daggerfall Knights of the Dragon" => [[7, 2, 162], [3, 2, 192], [4, 2, 193], [14, 2, 193], [15, 2, 192]],
}

#=============================================================================
# City exterior (tileset 2: Outside_A1-A5/B/C)
#=============================================================================
CW, CH = 72, 40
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
fill.call(29, 11, 30, CH - 1, "=")
# Market square
fill.call(25, 16, 34, 23, ":")

BUILDINGS = [
  ["Castle Daggerfall",        22, 5,  16, 4, 2, 68, 76, 7,  nil, { :char => "!Door2" }],
  ["Daggerfall Inn",           7,  24, 9,  3, 2, 64, 72, 4,  6,   {}],
  ["Daggerfall General Store", 40, 8,  6,  3, 2, 67, 73, 2,  4,   { :hours => :default }],
  ["Daggerfall Smithy",        40, 24, 7,  3, 2, 54, 58, 3,  2,   { :hours => :default }],
  ["Daggerfall Mages Guild",   17, 24, 8,  3, 2, 51, 59, 4,  4,   {}],
  ["Guard Barracks",           7,  8,  7,  3, 2, 51, 59, 3,  nil, { :locked => "The barracks is closed to civilians." }],
  ["House (Morten)",           48, 8,  5,  3, 2, 48, 56, 2,  nil, { :region => 518 }],
  ["House (Ashby)",            48, 24, 5,  3, 2, 48, 57, 2,  nil, { :region => 518, :difficulty => 40 }],
  ["Daggerfall Temple of Kynareth",   55, 6,  7, 3, 2, 68, 76, 3,  nil, {}],
  ["Daggerfall Knights of the Dragon", 55, 24, 8, 3, 2, 54, 58, 4, nil, {}],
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
[[6, 6], [6, 14], [16, 14], [53, 14], [53, 25], [6, 32], [20, 32], [44, 32],
 [16, 7], [39, 14], [16, 30], [53, 30], [39, 30]].each { |x, y| grid[y][x] = "t" }
[[7, 14], [8, 14], [44, 14], [45, 14], [44, 30], [45, 30]].each { |x, y| grid[y][x] = "f" }
[[12, 14], [37, 14]].each { |x, y| grid[y][x] = "k" }
[[26, 25], [33, 25]].each { |x, y| grid[y][x] = "b" }
[[27, 25], [34, 25]].each { |x, y| grid[y][x] = "c" }
[[24, 18], [35, 18]].each { |x, y| grid[y][x] = "w" }

SPOTS = {
  "G" => [28, 34], "H" => [31, 34],
  "V" => [27, 18], "W" => [32, 21],
  "C" => [15, 15], "B" => [45, 30],
  "N" => [26, 17],
}
SPOTS.each { |l, (x, y)| grid[y][x] = l }

city = map_for(CW, CH, 2, CITY_NAME, "<outdoor> Built by tools/data/make_daggerfall.rb; rerun it instead of editing by hand.")
city.autoplay_bgm = true
city.bgm = RPG::BGM.new("Town3", 90, 100)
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
  m = map_for(20, h, 3, d[:display], "Built by tools/data/make_daggerfall.rb; rerun it instead of editing by hand.")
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
  add_city.call(door_event(city_events.size + 1, "DF: Door: #{name}", dx, dy, to, opts))
end

# South gate exits (transfer to overworld)
[29, 30].each do |gx|
  add_city.call(make_event(city_events.size + 1, "DF: South gate", gx, CH - 1, :priority => 0, :trigger => 1) do |e|
    e.text("The road leads south from the city gates.")
    e.choices(["Leave the city", "Stay"]) do |i|
      next unless i == 0
      e.se("Open1")
      e.transfer(ow_id, DAGGER_OW[0], DAGGER_OW[1] + 1, 2, 0)
    end
  end)
end

say = lambda do |name, l, char, idx, lines, opts = {}, &blk|
  x, y = SPOTS[l]
  add_city.call(npc_event(city_events.size + 1, "DF: #{name}", x, y, char, idx, lines, opts, &blk))
end
say.call("Guard (south gate)", "G", "People4", 6, []) do |e|
  e.script(%q{df_watch(518, :line => "Halt! This is Daggerfall, seat of King\nGothryd. Mind yourself inside the walls.")})
end
say.call("Guard (south gate)", "H", "People4", 7, []) do |e|
  e.script(%q{df_watch(518, :line => "The castle's at the end of the north road.\nThe king holds audience in the great hall.")})
end
say.call("Market vendor", "V", "People6", 3,
  [["Fresh bread! Smoked fish! Finest in the", "Iliac Bay!"]], :dir => 2)
say.call("Market vendor", "W", "People6", 1,
  [["Herbs and tinctures, friend. Good for what", "ails you."]], :dir => 4) do |e|
  e.script("df_pickpocket(518)")
end
say.call("Citizen", "C", "People3", 5,
  [["Since the war with Sentinel, the city's not", "been the same. Taxes keep climbing."]], :wander => true)
say.call("Citizen", "B", "People2", 2,
  [["Lysandus is dead. Long live King Gothryd.", "That's what they say, anyhow."]], :wander => true)

nx, ny = SPOTS["N"]
add_city.call(make_event(city_events.size + 1, "DF: Crier", nx, ny, :char => "People5", :index => 4, :dir => 2) do |e|
  e.script(<<-'RUBY'.gsub(/^ {4}/, "").chomp)
    df_topics("OW: Daggerfall City",
      :greeting => "The crier pauses his round for you.",
      :rumors => [
        "Hear ye! King Gothryd and Queen Aubk-i\nhold court in Castle Daggerfall!",
        "Hear ye! The roads beyond the city are\nperilous. Arm yourselves before you go!",
        "Hear ye! The guilds seek able recruits.\nSpeak to the masters within!",
      ])
  RUBY
end)

# Aubk-i's letter: delivered by page shortly after arriving
letter_ev = make_event(city_events.size + 1, "DF: Aubk-i's letter",
                       ARRIVAL[0], ARRIVAL[1], :priority => 0, :trigger => 4) do |e|
  e.if_script("DF::MainQuest.past?(:brisienna_met) && !DF::MainQuest.letter_received?(:aubki)") do
    e.wait(60)
    e.script("df_mq_letter(:aubki)")
    e.self_switch("A")
  end
end
add_page(letter_ev, :self_switch => "A", :priority => 0)
add_city.call(letter_ev)

# Lhotun's letter: arrives in Daggerfall after Brisienna briefing
lhotun_ev = make_event(city_events.size + 1, "DF: Lhotun's letter",
                       ARRIVAL[0], ARRIVAL[1] - 1, :priority => 0, :trigger => 4) do |e|
  e.if_script("DF::MainQuest.past?(:brisienna_met) && !DF::MainQuest.letter_received?(:lhotun)") do
    e.wait(120)
    e.script("df_mq_letter(:lhotun)")
    e.self_switch("A")
  end
end
add_page(lhotun_ev, :self_switch => "A", :priority => 0)
add_city.call(lhotun_ev)

# Morgiah's letter: arrives in Daggerfall after Brisienna briefing
morgiah_ev = make_event(city_events.size + 1, "DF: Morgiah's letter",
                        ARRIVAL[0], ARRIVAL[1] - 2, :priority => 0, :trigger => 4) do |e|
  e.if_script("DF::MainQuest.past?(:brisienna_met) && !DF::MainQuest.letter_received?(:morgiah)") do
    e.wait(180)
    e.script("df_mq_letter(:morgiah)")
    e.self_switch("A")
  end
end
add_page(morgiah_ev, :self_switch => "A", :priority => 0)
add_city.call(morgiah_ev)

city.events = {}
city_events.each { |e| city.events[e.id] = e }

#--- interior events -----------------------------------------------------------
ievents = Hash.new { |h, k| h[k] = [] }
iadd = lambda do |name, label, letter, opts = {}, &blk|
  raise "#{name}: no #{letter}" unless interior_maps[name][1][:pos][letter]
  x, y = interior_maps[name][1][:pos][letter]
  e = make_event(ievents[name].size + 1, "DF: #{label}", x, y, opts, &blk)
  ievents[name] << e
  e
end

# Standard exits (interiors with an exterior door)
INTERIORS.each do |name|
  next if name == "Castle Queen's Quarters"
  next unless doors[name]
  dx, dy = doors[name][0], doors[name][1]
  iadd.call(name, "Exit", "X", :priority => 0, :trigger => 1) do |e|
    e.se("Move", 60)
    e.transfer(city_id, dx, dy + 1, 2, 0)
  end
end

# Queen's Quarters exit goes back to the castle above the passage door
cdx, cdy = interior_maps["Castle Daggerfall"][1][:pos]["D"]
iadd.call("Castle Queen's Quarters", "Exit", "X", :priority => 0, :trigger => 1) do |e|
  e.se("Move", 60)
  e.transfer(interior_ids["Castle Daggerfall"], cdx, cdy - 1, 8, 0)
end

#--- Castle Daggerfall events ---
castle = "Castle Daggerfall"
iadd.call(castle, "King Gothryd", "G", :char => "Actor1", :index => 0, :dir => 2) do |e|
  e.text("I am Gothryd, King of Daggerfall. What", "business have you in my court?")
  e.if_script("DF::MainQuest.past?(:brisienna_met)", lambda {
    e.text("If you have no business, then leave.", "The court has matters to attend to.")
  }) do
    e.text("The Empire is generous to send aid. Speak", "with my queen if you would be of service.")
  end
end

iadd.call(castle, "Queen Aubk-i", "A", :char => "People1", :index => 7, :dir => 2) do |e|
  e.script("df_mq_talk(:aubki)")
end

iadd.call(castle, "Treasury door", "T", :char => "!Door1", :index => 0, :pattern => 0, :walk => false) do |e|
  e.text("A heavy iron door, locked fast.", "The treasury of Castle Daggerfall.")
end

qx, qy = exits["Castle Queen's Quarters"]
iadd.call(castle, "Passage", "D", :char => "!Door1", :index => 0, :pattern => 0, :walk => false) do |e|
  e.se("Open1")
  e.route(0, [[17], [15, [3]], [18], [15, [3]], [19], [15, [3]]])
  e.transfer(interior_ids["Castle Queen's Quarters"], qx, qy - 1, 8, 0)
end

iadd.call(castle, "Guard (left)", "R", :char => "People4", :index => 6, :dir => 6) do |e|
  e.text("No weapons drawn in the great hall.")
end
iadd.call(castle, "Guard (right)", "Y", :char => "People4", :index => 7, :dir => 4) do |e|
  e.text("Move along. The king's business is not", "your entertainment.")
end
iadd.call(castle, "Servant", "S", :char => "People2", :index => 6, :dir => 4) do |e|
  e.text("The queen mother keeps her quarters through", "the passage on the east wall.")
end

#--- Castle Queen's Quarters ---
iadd.call("Castle Queen's Quarters", "Mynisera", "M", :char => "People1", :index => 3, :dir => 2) do |e|
  e.if_script("DF::MainQuest.past?(:brisienna_met)", lambda {
    e.text("I have no business with commoners today.", "Speak to the guard if you need directions.")
  }) do
    e.script("df_mq_talk(:mynisera)")
  end
end

#--- Daggerfall Inn ---
inn = "Daggerfall Inn"
iadd.call(inn, "Innkeeper", "K", :char => "People2", :index => 4) do |e|
  e.text("Welcome to the King's Rest.", "Finest beds in Daggerfall. What'll it be?")
  e.choices(["Rent a room (20 gold)", "Any news?", "Nothing"]) do |i|
    case i
    when 0
      e.if_script("$game_party.gold >= 20", lambda { e.text("Twenty gold for a room. Come back when you have it.") }) do
        e.gold(-20)
        e.text("Up the hall, first door on the left. Sleep well.")
        e.tint(-255, -255, -255, 0, 30)
        e.script("DF.rest_until((DF.cal.hour + 8) % 24)")
        e.tint(0, 0, 0, 0, 30)
        e.text("You wake rested. It is \\TIME.")
      end
    when 1
      e.script(<<-'RUBY'.gsub(/^ {8}/, "").chomp)
        df_say([
          "King Gothryd married Aubk-i after the war.\nSome say it was politics, not love.",
          "The old queen, Mynisera, keeps to her\nquarters in the castle. Doesn't come out much.",
          "They say Lysandus's ghost haunts the\nstreets at night. I bolt my doors.",
          "The guilds are always hiring. The Fighters\nGuild has chapters all along the coast.",
          "Don't wander the roads alone. Wolves and\nworse between here and Gothway Garden.",
        ].sample)
      RUBY
    end
  end
end
iadd.call(inn, "Patron (merchant)", "P", :char => "People3", :index => 4) do |e|
  e.text("Trade's been slow since the war. Sentinel's", "merchants won't deal with Daggerfall any more.")
end
iadd.call(inn, "Traveler", "Q", :char => "People2", :index => 2) do |e|
  e.text("I've come from Gothway Garden. Small place,", "but the inn there's cheap and the ale's honest.")
end
# Underking's agent (optional Act 2 investigation) — contacts you once you are
# the Emperor's agent.  The talk itself handles the quest's start/active/done.
iadd.call(inn, "Hooded Stranger", "U", :char => "People4", :index => 2, :dir => 2) do |e|
  e.if_script("DF::MainQuest.past?(:brisienna_met)", lambda {
    e.text("A hooded figure sits alone in the corner,", "watching the door and saying nothing.")
  }) do
    e.script("df_mq_talk(:underking_agent)")
  end
end
# Lady Brisienna's later meeting (Act 3) — she sends for you once the Emperor's
# letter is recovered, to ask you to retrieve the Totem from the treasury.
iadd.call(inn, "Lady Brisienna", "B", :char => "People1", :index => 1, :dir => 2) do |e|
  e.if_script("DF::MainQuest.past?(:letter_recovered)", lambda {
    e.text("A quiet woman nurses a drink by the wall,", "as if waiting for someone who is late.")
  }) do
    e.script("df_mq_talk(:brisienna_totem)")
  end
end

#--- Daggerfall General Store ---
store = "Daggerfall General Store"
iadd.call(store, "Shopkeeper", "K", :char => "People1", :index => 3) do |e|
  e.text("Welcome. We carry a bit of everything.", "Have a look around.")
  shop(e, ["Potion of Minor Health", "Potion of Health"].map { |n| [:item, find_id.call(items, n)] } +
          ranged_goods(weapons, find_id, %w(Iron Steel)) +
          ["Casual Clothes", "Apprentice's Robes", "Apprentice's Hood", "Magic Hood", "Magic Robes",
           "Leather Helm", "Leather Cuirass"].map { |n| [:armor, find_id.call(armors, n)] })
end

#--- Daggerfall Smithy ---
smithy = "Daggerfall Smithy"
iadd.call(smithy, "Blacksmith", "K", :char => "People5", :index => 4) do |e|
  e.text("Steel and iron, forged right here.", "What catches your eye?")
  shop(e, forge_goods(weapons, armors, find_id,
                      %w(Iron Steel Silver), %w(Chain Iron Steel Silver), %w(Iron Steel Silver)))
end

#--- Daggerfall Mages Guild ---
mages = "Daggerfall Mages Guild"
iadd.call(mages, "Guildmaster", "G", :char => "People6", :index => 0, :dir => 2) do |e|
  e.text("Magister Vanicia Dulin studies you over", "a sheaf of spell notes.")
  e.script("df_contract_report(40) || df_guildmaster(40)")
end
iadd.call(mages, "Guild mage", "M", :char => "People6", :index => 5, :dir => 2) do |e|
  e.text("The Guild rewards talent, not birth. Watch", "the board — the work pays, and it teaches.")
end
iadd.call(mages, "Contract board", "N") do |e|
  e.script("df_contract_board(40)")
end
iadd.call(mages, "Study desk", "S", :char => "!Other1", :index => 0, :pattern => 0, :fix => true) do |e|
  e.text("A desk heaped with tomes. Study the arcane", "for two hours?")
  e.choices(["Study", "Leave"]) do |i|
    next unless i == 0
    e.script("a = $game_party.leader\n" \
             "DF.tally(\"Destruction\", a, 10)\n" \
             "DF.cal.advance(120)\n" \
             "df_say(\"You pore over the tomes until the sigils blur.\")")
  end
end

#--- Daggerfall Temple of Kynareth ---
temple = "Daggerfall Temple of Kynareth"
iadd.call(temple, "Priestess of Kynareth", "K", :char => "People1", :index => 6) do |e|
  e.text("Kynareth is the goddess of the heavens,", "the winds, and all living things.")
  e.choices(["Healing", "Donate 50 gold", "Joining the temple", "Leave"]) do |i|
    case i
    when 0
      e.if_script("DF.member?(35)", lambda {
        e.if_script("$game_party.gold >= 20", lambda { e.text("Healing asks a donation of 20 gold.", "Come back when you can give it.") }) do
          e.gold(-20)
          e.se("Saint4")
          e.recover_all
          e.text("A clean wind seems to pass through you.")
        end
      }) do
        e.se("Saint4")
        e.recover_all
        e.text("For one of our own, no charge. Walk free.")
      end
    when 1
      e.if_script("$game_party.gold >= 50", lambda { e.text("Give what you can, when you can.") }) do
        e.gold(-50)
        e.script("DF.change_rep(35, 2, true)")
        e.text("Kynareth smiles on an open hand. Thank you.")
      end
    when 2
      e.script("df_guildmaster(35)")
    end
  end
end
iadd.call(temple, "Acolyte", "A", :char => "People2", :index => 6) do |e|
  e.text("We tend the sky-shrine and the wild places.", "The wind carries every prayer, the priestess says.")
end

#--- Daggerfall Knights of the Dragon ---
knights = "Daggerfall Knights of the Dragon"
iadd.call(knights, "Knight Commander", "G", :char => "Actor3", :index => 6, :dir => 2) do |e|
  e.text("Knight Commander Dorian, in dragon-crested", "mail, measures you. \"Daggerfall breeds few worthy.\"")
  e.script("df_contract_report(368) || df_guildmaster(368)")
end
iadd.call(knights, "Knight of the Dragon", "M", :char => "People4", :index => 2, :dir => 2) do |e|
  e.text("We are King Gothryd's sworn shield. Prove", "yourself on the board, then wear the dragon.")
end
iadd.call(knights, "Duty board", "N") do |e|
  e.script("df_contract_board(368)")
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
L.log("now rerun tools/data/make_overworld.rb to wire the overworld entrance")
