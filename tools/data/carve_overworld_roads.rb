# Opens overworld entrances so you can stand next to each and press action.
#
# For every entrance it stamps a small walkable plaza (the ring around it; the
# centre stays solid so you still press action to enter) and, if the entrance is
# sealed inside blocked "mountain" tiles, a short road over land/rock to the
# nearest sizeable landmass. It is SEA-AWARE: it never paves water, so the
# landmasses stay separated by the Iliac Bay (that gap is crossed by the boat,
# not on foot).
#
# Run AFTER make_overworld.rb (entrances) and paint_overworld_land.rb (land).
# Idempotent; re-verifies and logs CARVE PASS / CARVE FAIL.
#   bash tools/datatool.sh tools/data/carve_overworld_roads.rb
L = DF::DataTool
begin
  DataManager.load_normal_database if $data_tilesets.nil?
rescue Exception => e
  L.log("db load err: #{e.class} #{e.message}")
end
$game_system        ||= Game_System.new
$game_switches      ||= Game_Switches.new
$game_variables     ||= Game_Variables.new
$game_self_switches ||= Game_SelfSwitches.new
$game_actors        ||= Game_Actors.new
$game_party         ||= Game_Party.new
$game_troop         ||= Game_Troop.new
$game_map           ||= Game_Map.new
$game_player        ||= Game_Player.new

GROUND  = 2912
MIN_LAND = 100   # a landmass this big counts as a real shore to connect to

ow = $data_mapinfos.keys.find { |k| $data_mapinfos[k].name == "WorldMap2" }
$game_map.setup(ow)
w, h = $game_map.width, $game_map.height

# Lore-only markers that are reached by teleport, not on foot (docs/main_quest_locations.md).
SKIP = ["OW: Mantellan Crux"]

hubs = {}
$game_map.events.each_value do |e|
  n = e.instance_variable_get(:@event).name
  hubs[[e.x, e.y]] = n if n =~ /^OW: / && !SKIP.include?(n)
end
hubs[[34, 50]] ||= "Privateer's Hold (ev20)"
centers = {}; hubs.each_key { |c| centers[c] = true }

DIRS4 = [[0, 1, 2], [0, -1, 8], [-1, 0, 4], [1, 0, 6]]
def land?(x, y)
  $game_map.valid?(x, y) &&
    ($game_map.passable?(x, y, 2) || $game_map.passable?(x, y, 8) ||
     $game_map.passable?(x, y, 4) || $game_map.passable?(x, y, 6))
end
def sea?(x, y)
  $game_map.valid?(x, y) && !land?(x, y) &&
    ($game_map.ship_passable?(x, y) || $game_map.boat_passable?(x, y))
end
def can_walk?(x, y, dir, nx, ny)
  $game_map.valid?(nx, ny) && $game_map.passable?(x, y, dir) && $game_map.passable?(nx, ny, 10 - dir)
end

# Label every land tile with its component id and record component sizes.
def components
  comp = {}; size = Hash.new(0); id = 0
  (0...$game_map.width).each do |x|
    (0...$game_map.height).each do |y|
      next unless land?(x, y)
      next if comp[[x, y]]
      id += 1; q = [[x, y]]; head = 0; comp[[x, y]] = id
      until head >= q.size
        cx, cy = q[head]; head += 1; size[id] += 1
        DIRS4.each do |dx, dy, dir|
          nx, ny = cx + dx, cy + dy
          next if comp[[nx, ny]]
          next unless can_walk?(cx, cy, dir, nx, ny)
          comp[[nx, ny]] = id; q.push([nx, ny])
        end
      end
    end
  end
  [comp, size]
end

comp, size = components
L.log("land components: #{size.size}; biggest #{size.values.max}")

map = load_data(sprintf("Data/Map%03d.rvdata2", ow))
def stamp(map, x, y)
  map.data[x, y, 0] = 2912; map.data[x, y, 1] = 0; map.data[x, y, 2] = 0; map.data[x, y, 3] = 0
end

# Carve a road from a start ring-tile to the nearest big-landmass land tile,
# travelling only over land or blocked tiles (never sea). Returns stamped tiles.
def road_to_land(sx, sy, comp, size, centers)
  q = [[sx, sy]]; head = 0; prev = { [sx, sy] => nil }
  until head >= q.size
    x, y = q[head]; head += 1
    if (c = comp[[x, y]]) && size[c] >= MIN_LAND && !(x == sx && y == sy)
      path = []; cur = [x, y]
      while cur; path << cur; cur = prev[cur]; end
      return path
    end
    DIRS4.each do |dx, dy, _|
      nx, ny = x + dx, y + dy
      next if nx < 0 || ny < 0 || nx >= 320 || ny >= 160
      next if prev.has_key?([nx, ny])
      next if sea?(nx, ny)             # never pave the sea
      next if centers[[nx, ny]]        # never pave another entrance's solid tile
      prev[[nx, ny]] = [x, y]; q.push([nx, ny])
    end
  end
  nil
end

carved = {}
stamped = 0
hubs.each do |(ex, ey), name|
  # plaza ring: pave blocked tiles, leave sea and other centres alone
  ring = []
  (-1..1).each do |ox|
    (-1..1).each do |oy|
      next if ox == 0 && oy == 0
      px, py = ex + ox, ey + oy
      next unless $game_map.valid?(px, py)
      next if centers[[px, py]]
      ring << [px, py]
      if !land?(px, py) && !sea?(px, py)   # blocked -> pave
        stamp(map, px, py); carved[[px, py]] = true; stamped += 1
      end
    end
  end
  # a ring tile to start a road from (prefer one already on land)
  start = ring.find { |px, py| land?(px, py) } || ring.first
  big = start && comp[[start[0], start[1]]] && size[comp[[start[0], start[1]]]] >= MIN_LAND
  if start && !big
    path = road_to_land(start[0], start[1], comp, size, centers)
    if path
      path.each { |px, py| next if carved[[px, py]] || centers[[px, py]]; stamp(map, px, py); carved[[px, py]] = true; stamped += 1 }
      L.log(sprintf("  %-26s road %d tiles from plaza to landmass", name, path.size))
    else
      L.log(sprintf("  %-26s plaza only (no land road without crossing sea)", name))
    end
  end
end
save_data(map, sprintf("Data/Map%03d.rvdata2", ow))
L.log("stamped #{stamped} tiles; saved Map#{sprintf('%03d', ow)}")

# verify: every entrance has a standable neighbour; report its landmass size
$game_map = Game_Map.new
$game_map.setup(ow)
comp2, size2 = components
bad = 0
hubs.each do |(ex, ey), name|
  nb = DIRS4.map { |dx, dy, dir| [ex + dx, ey + dy, dir] }
             .find { |nx, ny, dir| can_walk?(nx, ny, 10 - dir, ex, ey) || (land?(nx, ny) && can_walk?(ex, ey, dir, nx, ny)) }
  stand = DIRS4.find { |dx, dy, _| land?(ex + dx, ey + dy) }
  ok = !stand.nil?
  bad += 1 unless ok
  lm = stand ? size2[comp2[[ex + stand[0], ey + stand[1]]]] : 0
  L.log(sprintf("  CARVE %s %-26s standable=%s landmass=%d", ok ? "ok:" : "FAIL:", name, ok, lm))
end
L.log(bad == 0 ? "CARVE PASS: all #{hubs.size} entrances standable" : "CARVE FAIL: #{bad} entrances sealed")
