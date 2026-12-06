# Paints the two overworld regions whose land was never drawn (left as black /
# blocked void): the NW Daggerfall landmass and the East Wayrest/Menevia coast.
# Blocked tiles inside each region box become walkable land; existing sea (the
# Iliac Bay) is left alone so the boat crossing still has water. Each main hub
# in those regions also gets a small land patch so it sits on a reachable coast.
#
# Run BEFORE make_overworld.rb / carve_overworld_roads.rb (it only paints ground;
# those place and connect the entrances). Idempotent.
#   bash tools/datatool.sh tools/data/paint_overworld_land.rb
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

GROUND = 2912   # A2 field-ground autotile centre (flag 0x600: walk yes, sea no)

ow = $data_mapinfos.keys.find { |k| $data_mapinfos[k].name == "WorldMap2" }
$game_map.setup(ow)
w, h = $game_map.width, $game_map.height
data = $game_map.instance_variable_get(:@map).data

def blocked?(x, y)
  foot = $game_map.passable?(x, y, 2) || $game_map.passable?(x, y, 8) ||
         $game_map.passable?(x, y, 4) || $game_map.passable?(x, y, 6)
  return false if foot
  !($game_map.ship_passable?(x, y) || $game_map.boat_passable?(x, y))   # not sea
end

# region boxes [x0,y0,x1,y1] inclusive
NW   = [20, 40, 96, 90]     # Daggerfall landmass (Hold, Daggerfall)
EAST = [242, 54, 298, 94]   # Wayrest / Menevia coast

# hubs that must sit on land (fill a small disk even over sea, to form a coast)
HUBS = {
  "Privateer's Hold" => [34, 50],
  "Daggerfall"       => [66, 68],
  "Wayrest"          => [274, 78],
  "Woodborne Hall"   => [274, 62],
  "Lysandus' Tomb"   => [254, 67],
}
DISK = 5

map = load_data(sprintf("Data/Map%03d.rvdata2", ow))
def stamp(map, x, y)
  map.data[x, y, 0] = 2912
  map.data[x, y, 1] = 0
  map.data[x, y, 2] = 0
  map.data[x, y, 3] = 0
end

painted = 0
[NW, EAST].each do |x0, y0, x1, y1|
  (x0..x1).each do |x|
    (y0..y1).each do |y|
      next unless $game_map.valid?(x, y)
      if blocked?(x, y)
        stamp(map, x, y); painted += 1
      end
    end
  end
end
L.log("converted #{painted} blocked tiles to land in the two regions")

disk = 0
HUBS.each do |name, (hx, hy)|
  (-DISK..DISK).each do |ox|
    (-DISK..DISK).each do |oy|
      next if ox * ox + oy * oy > DISK * DISK
      x, y = hx + ox, hy + oy
      next unless $game_map.valid?(x, y)
      stamp(map, x, y); disk += 1
    end
  end
end
L.log("stamped #{disk} hub-coast tiles around #{HUBS.size} hubs")

save_data(map, sprintf("Data/Map%03d.rvdata2", ow))
L.log("saved Map#{sprintf('%03d', ow)}")

# --- recon the result (sea between landmasses is intentional: the boat crosses it) ---
$game_map = Game_Map.new
$game_map.setup(ow)

DIRS4 = [[0, 1, 2], [0, -1, 8], [-1, 0, 4], [1, 0, 6]]
def land?(x, y)
  $game_map.valid?(x, y) &&
    ($game_map.passable?(x, y, 2) || $game_map.passable?(x, y, 8) ||
     $game_map.passable?(x, y, 4) || $game_map.passable?(x, y, 6))
end
def land_flood(sx, sy, cap = 40000)
  seen = {}; return seen unless land?(sx, sy)
  seen[[sx, sy]] = true; q = [[sx, sy]]; head = 0
  until head >= q.size || seen.size >= cap
    x, y = q[head]; head += 1
    DIRS4.each do |dx, dy, dir|
      nx, ny = x + dx, y + dy
      next if seen[[nx, ny]]
      next unless $game_map.valid?(nx, ny) && $game_map.passable?(x, y, dir) && $game_map.passable?(nx, ny, 10 - dir)
      seen[[nx, ny]] = true; q.push([nx, ny])
    end
  end
  seen
end
def classify2(x, y)
  foot = $game_map.passable?(x, y, 2) || $game_map.passable?(x, y, 8) ||
         $game_map.passable?(x, y, 4) || $game_map.passable?(x, y, 6)
  return "." if foot
  return "~" if $game_map.ship_passable?(x, y) || $game_map.boat_passable?(x, y)
  "#"
end
counts = Hash.new(0)
w.times { |x| h.times { |y| counts[classify2(x, y)] += 1 } }
L.log("post-paint: land=#{counts['.']} sea=#{counts['~']} blocked=#{counts['#']}")
HUBS.each { |name, (hx, hy)| L.log(sprintf("  %-18s [%3d,%3d] = %s", name, hx, hy, classify2(hx, hy))) }

# small ASCII of each region
[["NW", NW], ["EAST", EAST]].each do |tag, (x0, y0, x1, y1)|
  L.log("#{tag} region #{[x0, y0, x1, y1].inspect}")
  (y0..y1).step(2) do |y|
    row = ""
    (x0..x1).step(2) { |x| row << classify2(x, y) }
    L.log(sprintf("  %3d %s", y, row))
  end
end

# informational: which hubs share a walkable landmass (sea gaps are for the boat)
sig = {}
HUBS.each do |name, (hx, hy)|
  comp = land_flood(hx, hy)
  key = comp.empty? ? nil : comp.keys.min
  sig[name] = [key, comp.size]
end
groups = Hash.new { |h, k| h[k] = [] }
sig.each { |name, (key, _sz)| groups[key] << name }
L.log("landmass groups (foot-connected sets; separate groups need the boat):")
groups.each { |key, names| L.log("  #{names.join(' + ')}  (#{sig[names.first][1]} tiles)") }
