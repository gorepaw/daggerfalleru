# Builds Sentinel City: the city map, Castle Sentinel (Prince Lhotun,
# Queen Akorithi), inn, general store, and smithy.  Lhotun gives the
# mq_lhotun quest (The Lost Prince).  Rerunnable.  Editor must be closed.
#   bash tools/datatool.sh tools/data/make_sentinel.rb

eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")
L = DF::DataTool
CITY_NAME = "Sentinel City"
ARRIVAL   = [20, 24, 8]              # inside south gate, facing up

infos = load_data("Data/MapInfos.rvdata2")
city_id = infos.keys.find { |k| infos[k].name == CITY_NAME }
unless city_id
  city_id = infos.keys.max + 1
  info = RPG::MapInfo.new
  info.name = CITY_NAME
  info.order = infos.values.map { |i| i.order }.max + 1
  infos[city_id] = info
end

INTERIORS = ["Castle Sentinel", "Sentinel Inn", "Sentinel General Store", "Sentinel Smithy",
             "Sentinel Thieves Guild", "Sentinel Temple of Zenithar", "Sentinel Knights of the Flame"]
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

backup_once(["Data/MapInfos.rvdata2"], "before-sentinel")
save_data(infos, "Data/MapInfos.rvdata2")

items   = load_data("Data/Items.rvdata2")
weapons = load_data("Data/Weapons.rvdata2")
armors  = load_data("Data/Armors.rvdata2")
find_id = lambda { |list, name| (1...list.size).find { |k| list[k] && list[k].name == name } or raise "no #{name}" }
POTION = find_id.call(items, "Potion of Minor Health")

#--- shared helpers (identical to Gothway/Daggerfall) ---------------------------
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

interiors["Castle Sentinel"] = {
  :walls => :stone,
  :floors => { "." => [STONE_FLOOR, :stone], "," => [[:auto, RUG], :stone] },
  :display => "Castle Sentinel",
  :plan => [
    "####################",
    "####################",
    "####################",
    "#p...de........p...#",
    "#...........L....K.#",
    "#p.........,.....p.#",
    "#..........,.......#",
    "#..ttt.....,..ttt..#",
    "#..........,.......#",
    "#R..............S.Y#",
    "########X###########",
  ],
}

interiors["Sentinel Inn"] = {
  :walls => :wood,
  :floors => { "." => [WOOD_FLOOR, :wood] },
  :display => "Sentinel Inn",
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
    "#f..P.....Q.......c#",
    "#########X##########",
  ],
}

interiors["Sentinel General Store"] = {
  :walls => :wood,
  :floors => { "." => [WOOD_FLOOR, :wood] },
  :display => "Sentinel General Store",
  :plan => [
    "####################",
    "####################",
    "####################",
    "#l.h.h.l...........#",
    "#..................b#",
    "#......K...........#",
    "#..................b#",
    "#l.h.h.l..........c#",
    "#########X##########",
  ],
}

interiors["Sentinel Smithy"] = {
  :walls => :stone,
  :floors => { "." => [STONE_FLOOR, :stone] },
  :display => "Sentinel Smithy",
  :plan => [
    "####################",
    "####################",
    "####################",
    "#b.........f......b#",
    "#.....K............#",
    "#..................b#",
    "#.b................#",
    "#b.................#",
    "#########X##########",
  ],
}

interiors["Sentinel Thieves Guild"] = {
  :walls => :stone,
  :floors => { "." => [STONE_FLOOR, :stone] },
  :display => "Thieves Guild",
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

interiors["Sentinel Temple of Zenithar"] = {
  :walls => :stone,
  :floors => { "." => [STONE_FLOOR, :stone], "," => [[:auto, RUG], :stone] },
  :display => "Temple of Zenithar",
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

interiors["Sentinel Knights of the Flame"] = {
  :walls => :stone,
  :floors => { "." => [STONE_FLOOR, :stone] },
  :display => "Knights of the Flame",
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
  "Castle Sentinel" => [[4, 2, 166], [15, 2, 160]],
  "Sentinel Inn" => [[3, 2, 166], [9, 2, 160]],
  "Sentinel Smithy" => [[6, 2, 193]],
  "Sentinel Thieves Guild" => [[7, 2, 162]],
  "Sentinel Temple of Zenithar" => [[8, 2, 35], [9, 2, 35]],
  "Sentinel Knights of the Flame" => [[7, 2, 162], [3, 2, 192], [4, 2, 193], [14, 2, 193], [15, 2, 192]],
}

#=============================================================================
# City exterior (tileset 2: Outside)
#=============================================================================
CW, CH = 52, 30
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
fill.call(3, 3, CW - 4, 4, "#"); fill.call(3, 25, CW - 4, 26, "#")
fill.call(3, 3, 4, 26, "#"); fill.call(CW - 5, 3, CW - 4, 26, "#")
# Roads
fill.call(5, 14, CW - 6, 15, "=")   # E-W road
fill.call(19, 9, 20, CH - 1, "=")   # N-S road through south hedge
# Market area
fill.call(16, 11, 23, 13, ":")

BUILDINGS = [
  ["Castle Sentinel",        12, 5,  16, 4, 2, 68, 76, 7,  nil, { :char => "!Door2" }],
  ["Sentinel Inn",            6, 17,  9, 3, 2, 64, 72, 4,   6, {}],
  ["Sentinel General Store", 26, 7,   6, 3, 2, 67, 73, 2,   4, { :hours => :default }],
  ["Sentinel Smithy",        26, 17,  7, 3, 2, 54, 58, 3,   2, { :hours => :default }],
  ["Sentinel Thieves Guild",         34, 6,  6, 3, 2, 51, 59, 2,  nil, {}],
  ["Sentinel Knights of the Flame",  41, 6,  6, 3, 2, 54, 58, 3,  nil, {}],
  ["Sentinel Temple of Zenithar",    37, 17, 8, 3, 2, 68, 76, 4,  nil, {}],
]
BUILDINGS.each do |name, x, y, w, rh, wh, *_|
  fill.call(x, y, x + w - 1, y + rh + wh - 1, " ")
end
BUILDINGS.each do |name, x, y, w, rh, wh, rk, wk, ddx, *_|
  dx, dy = x + ddx, y + rh + wh
  ys = dy < 14 ? (dy..13) : (16..dy)
  ys.each { |yy| grid[yy][dx] = "=" if grid[yy][dx] == "." }
end

# Decor
[[6, 6], [6, 10], [33, 6], [33, 10], [6, 23], [33, 23], [15, 23]].each { |x, y| grid[y][x] = "t" }
[[7, 10], [32, 10]].each { |x, y| grid[y][x] = "f" }

SPOTS = {
  "G" => [18, 24], "H" => [21, 24],   # south gate guards
  "V" => [17, 12], "W" => [22, 14],   # market NPCs
  "C" => [10, 10], "N" => [30, 23],   # citizen, crier
}
SPOTS.each { |l, (x, y)| grid[y][x] = l }

city = map_for(CW, CH, 2, CITY_NAME, "<outdoor> Built by tools/data/make_sentinel.rb; rerun it instead of editing by hand.")
city.autoplay_bgm = true
city.bgm = RPG::BGM.new("Town2", 90, 100)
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

#--- interiors: paint -----------------------------------------------------------
interior_maps = {}
exits = {}
interiors.each do |name, d|
  plan_rows = d[:plan]
  h = [plan_rows.size + 1, 13].max
  m = map_for(20, h, 3, d[:display], "Built by tools/data/make_sentinel.rb; rerun it instead of editing by hand.")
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
  add_city.call(door_event(city_events.size + 1, "SN: Door: #{name}", dx, dy, to, opts))
end

# South gate exits
[19, 20].each do |gx|
  add_city.call(make_event(city_events.size + 1, "SN: South gate", gx, CH - 1, :priority => 0, :trigger => 1) do |e|
    e.text("The road leads south from the city gates.")
    e.choices(["Leave the city", "Stay"]) do |i|
      next unless i == 0
      e.se("Move", 60)
      # Patched by make_overworld.rb
      e.script("$game_temp.reserve_common_event(0)")
    end
  end)
end

# City NPCs (position from SPOTS)
say = lambda do |name, letter, char, idx, lines, opts = {}, &blk|
  x, y = cplan[:pos][letter]
  add_city.call(npc_event(city_events.size + 1, "SN: #{name}", x, y, char, idx, lines, opts, &blk))
end
say.call("Guard (south gate)", "G", "People4", 6, []) do |e|
  e.script(%q{df_watch(523, :line => "Sentinel welcomes travelers. Mind\nyourself inside the walls.")})
end
say.call("Guard (south gate)", "H", "People4", 7, []) do |e|
  e.script(%q{df_watch(523, :line => "The castle's at the end of the north\nroad. Prince Lhotun speaks with visitors.")})
end
say.call("Market vendor", "V", "People6", 3,
  [["Fresh dates from the orchards! Finest in", "Hammerfell!"]])
say.call("Merchant", "W", "People3", 5,
  [["Trade is better since the war ended, but the", "roads are still dangerous."]]) do |e|
  e.script("df_pickpocket(523)")
end
say.call("Citizen", "C", "People2", 2,
  [["Sentinel is the jewel of Hammerfell.", "Queen Akorithi keeps the peace."]])
say.call("Town crier", "N", "People5", 2, []) do |e|
  e.script(<<-'RUBY'.gsub(/^ {4}/, "").chomp)
    df_topics("OW: Sentinel City",
      :greeting => "The crier pauses his round for you.",
      :rumors => [
        "Queen Akorithi rules wisely. Sentinel\nhas prospered since the war's end.",
        "Prince Lhotun keeps to himself mostly.\nA studious young man, they say.",
        "The old crypt in the eastern hills is\nhaunted. Only a fool would explore it.",
        "King Gothryd of Daggerfall married a\nSentinel princess, they say.",
      ])
  RUBY
end

city.events = {}
city_events.each { |e| city.events[e.id] = e }

#--- interior events -----------------------------------------------------------
ievents = Hash.new { |h, k| h[k] = [] }
iadd = lambda do |name, label, letter, opts = {}, &blk|
  raise "#{name}: no #{letter}" unless interior_maps[name][1][:pos][letter]
  x, y = interior_maps[name][1][:pos][letter]
  e = make_event(ievents[name].size + 1, "SN: #{label}", x, y, opts, &blk)
  ievents[name] << e
  e
end

# Standard exits
INTERIORS.each do |name|
  next unless doors[name]
  dx, dy = doors[name][0], doors[name][1]
  iadd.call(name, "Exit", "X", :priority => 0, :trigger => 1) do |e|
    e.se("Move", 60)
    e.transfer(city_id, dx, dy + 1, 2, 0)
  end
end

#--- Castle Sentinel events ---
castle = "Castle Sentinel"
iadd.call(castle, "Prince Lhotun", "L", :char => "Actor2", :index => 0, :dir => 2) do |e|
  e.script("df_mq_talk(:lhotun)")
end

iadd.call(castle, "Queen Akorithi", "K", :char => "People1", :index => 7, :dir => 4) do |e|
  e.if_script("DF::MainQuest.past?(:brisienna_met)", lambda {
    e.text("I am Akorithi, Queen of Sentinel.", "What business brings you to my court?")
  }) do
    e.text("You have the bearing of one on a mission.", "Speak with my son if you would be of service.")
  end
end

iadd.call(castle, "Guard (left)", "R", :char => "People4", :index => 6, :dir => 6) do |e|
  e.text("The prince receives visitors in the great hall.")
end
iadd.call(castle, "Guard (right)", "Y", :char => "People4", :index => 7, :dir => 4) do |e|
  e.text("No weapons drawn in the great hall.")
end
iadd.call(castle, "Servant", "S", :char => "People2", :index => 6, :dir => 4) do |e|
  e.text("The queen keeps a fine court.", "May I fetch you anything? No? Very well.")
end

#--- Sentinel Inn ---
inn = "Sentinel Inn"
iadd.call(inn, "Innkeeper", "K", :char => "People2", :index => 4) do |e|
  e.text("Welcome to the Desert Rose.", "Finest lodgings in Sentinel. What'll it be?")
  e.choices(["Rent a room (20 gold)", "Any news?", "Nothing"]) do |i|
    case i
    when 0
      e.if_script("$game_party.gold >= 20", lambda { e.text("Twenty gold for a room. Come back when you have it.") }) do
        e.gold(-20)
        e.text("Down the hall, second door. Sleep well.")
        e.tint(-255, -255, -255, 0, 30)
        e.script("DF.rest_until((DF.cal.hour + 8) % 24)")
        e.tint(0, 0, 0, 0, 30)
        e.text("You wake rested. It is \\TIME.")
      end
    when 1
      e.script(<<-'RUBY'.gsub(/^ {8}/, "").chomp)
        df_say([
          "Prince Lhotun has been asking about some\nold family history lately. Strange business.",
          "There's an old crypt in the eastern hills.\nFolk say the Underking's servants dug it.",
          "Queen Akorithi rules well, but she's\ngetting on in years. Sentinel needs an heir.",
          "Daggerfall's a long walk northwest.\nStick to the roads and you might survive.",
          "The guilds in Gothway Garden are always\nlooking for able hands.",
        ].sample)
      RUBY
    end
  end
end
iadd.call(inn, "Redguard warrior", "P", :char => "People4", :index => 2) do |e|
  e.text("I served in the war against Daggerfall.", "Glad those days are over.")
end
iadd.call(inn, "Traveler", "Q", :char => "People3", :index => 4) do |e|
  e.text("I've been to every port in the Bay.", "Sentinel's the warmest by far.")
end

#--- Sentinel General Store ---
store = "Sentinel General Store"
iadd.call(store, "Shopkeeper", "K", :char => "People1", :index => 3) do |e|
  e.text("Welcome. We carry a bit of everything.", "Have a look around.")
  shop(e, [[:item, POTION]] +
          ["Iron Dagger", "Iron Staff", "Iron Bow"].map { |n| [:weapon, find_id.call(weapons, n)] } +
          ["Casual Clothes", "Apprentice's Robes", "Apprentice's Hood", "Leather Helm", "Leather Cuirass"].map { |n| [:armor, find_id.call(armors, n)] })
end

#--- Sentinel Smithy ---
smithy = "Sentinel Smithy"
iadd.call(smithy, "Blacksmith", "K", :char => "People5", :index => 4) do |e|
  e.text("Sentinel steel, forged in desert heat.", "What catches your eye?")
  shop(e, ["Iron Shortsword", "Iron Longsword", "Iron Broadsword", "Iron Axe", "Iron Mace", "Iron Warhammer",
           "Steel Dagger", "Steel Shortsword", "Steel Longsword", "Steel Axe", "Steel Mace"].map { |n| [:weapon, find_id.call(weapons, n)] } +
          ["Chain Helm", "Chain Cuirass", "Iron Helm", "Iron Cuirass", "Iron Buckler", "Iron Round Shield", "Steel Buckler"].map { |n| [:armor, find_id.call(armors, n)] })
end

#--- Sentinel Thieves Guild ---
thieves = "Sentinel Thieves Guild"
iadd.call(thieves, "Guildmaster", "G", :char => "Actor1", :index => 7, :dir => 2) do |e|
  e.text("Guildmistress Nadiza weighs you from the", "shadow. \"The Guild could use quick hands.\"")
  e.script("df_contract_report(42) || df_guildmaster(42)")
end
iadd.call(thieves, "Guild thief", "M", :char => "People4", :index => 5, :dir => 2) do |e|
  e.text("Rule one: don't get caught. Rule two:", "the board pays better than any purse you'll cut.")
end
iadd.call(thieves, "Jobs board", "N") do |e|
  e.script("df_contract_board(42)")
end
iadd.call(thieves, "Practice locks", "D", :char => "!Other1", :index => 0, :pattern => 0, :fix => true) do |e|
  e.text("A rack of ruined locks for practice.", "Work them for two hours?")
  e.choices(["Practice", "Leave"]) do |i|
    next unless i == 0
    e.script("a = $game_party.leader\n" \
             "DF.tally(\"Lockpicking\", a, 10)\n" \
             "DF.cal.advance(120)\n" \
             "df_say(\"You coax tumblers until your fingers cramp.\")")
  end
end

#--- Sentinel Temple of Zenithar ---
temple = "Sentinel Temple of Zenithar"
iadd.call(temple, "Priest of Zenithar", "K", :char => "People1", :index => 6) do |e|
  e.text("Zenithar blesses honest work and fair trade.", "How may the temple serve you?")
  e.choices(["Healing", "Donate 50 gold", "Joining the temple", "Leave"]) do |i|
    case i
    when 0
      e.if_script("DF.member?(22)", lambda {
        e.if_script("$game_party.gold >= 20", lambda { e.text("Healing asks a donation of 20 gold.", "Come back when you can give it.") }) do
          e.gold(-20)
          e.se("Saint4")
          e.recover_all
          e.text("Strength returns to your limbs.")
        end
      }) do
        e.se("Saint4")
        e.recover_all
        e.text("For one of our own, no charge. Prosper.")
      end
    when 1
      e.if_script("$game_party.gold >= 50", lambda { e.text("Give what you can, when you can.") }) do
        e.gold(-50)
        e.script("DF.change_rep(22, 2, true)")
        e.text("Zenithar values a fair gift. Thank you.")
      end
    when 2
      e.script("df_guildmaster(22)")
    end
  end
end
iadd.call(temple, "Acolyte", "A", :char => "People2", :index => 6) do |e|
  e.text("We keep the ledgers and bless the caravans.", "Trade is a kind of prayer, the priest says.")
end

#--- Sentinel Knights of the Flame ---
knights = "Sentinel Knights of the Flame"
iadd.call(knights, "Order master", "G", :char => "Actor3", :index => 6, :dir => 2) do |e|
  e.text("Knight Commander Volkan, scarred and in red,", "regards you. \"The Flame takes only the worthy.\"")
  e.script("df_contract_report(410) || df_guildmaster(410)")
end
iadd.call(knights, "Knight of the Flame", "M", :char => "People4", :index => 2, :dir => 2) do |e|
  e.text("We guard Sentinel and its roads. Prove", "yourself on the board and you may wear the red.")
end
iadd.call(knights, "Duty board", "N") do |e|
  e.script("df_contract_board(410)")
end
iadd.call(knights, "Training yard", "D", :char => "!Other1", :index => 0, :pattern => 0, :fix => true) do |e|
  e.text("A pell scarred by a thousand blows.", "Drill the long blade for two hours?")
  e.choices(["Drill", "Leave"]) do |i|
    next unless i == 0
    e.script("a = $game_party.leader\n" \
             "DF.tally(\"Long Blade\", a, 10)\n" \
             "DF.cal.advance(120)\n" \
             "df_say(\"You cut at the pell until your shoulders burn.\")")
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
