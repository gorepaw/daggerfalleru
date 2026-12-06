# Shared helpers for the map generators in tools/data (autotile shapes, event
# command builder, event pages). Load at the top of a data script with:
#   eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")

#--- tile ids ------------------------------------------------------------------
# Autotile kinds count from A1 (A1 0-15, A2 16-47, A3 48-79, A4 80-127).
def autotile_id(kind, shape); 2048 + kind * 48 + shape; end
def a5_id(index); 1536 + index; end            # A5 sheet, left to right, top to bottom
def c_id(index); 256 + index; end              # C sheet (B sheet ids are the index itself)

#--- autotile shapes (RPG Maker's 48-shape floor and 16-shape wall rules) -----
# same?(dx, dy) -> true when that neighbour joins this autotile.
def floor_shape(same)
  l, r, u, d = same.call(-1, 0), same.call(1, 0), same.call(0, -1), same.call(0, 1)
  tl, tr = same.call(-1, -1), same.call(1, -1)
  bl, br = same.call(-1, 1), same.call(1, 1)
  open = (l ? 0 : 1) | (u ? 0 : 2) | (r ? 0 : 4) | (d ? 0 : 8)
  case open
  when 0  then (tl ? 0 : 1) | (tr ? 0 : 2) | (br ? 0 : 4) | (bl ? 0 : 8)
  when 1  then 16 + (tr ? 0 : 1) + (br ? 0 : 2)
  when 2  then 20 + (br ? 0 : 1) + (bl ? 0 : 2)
  when 4  then 24 + (bl ? 0 : 1) + (tl ? 0 : 2)
  when 8  then 28 + (tl ? 0 : 1) + (tr ? 0 : 2)
  when 5  then 32
  when 10 then 33
  when 3  then 34 + (br ? 0 : 1)
  when 6  then 36 + (bl ? 0 : 1)
  when 12 then 38 + (tl ? 0 : 1)
  when 9  then 40 + (tr ? 0 : 1)
  when 7  then 42
  when 11 then 43
  when 13 then 44
  when 14 then 45
  else 46
  end
end

def wall_shape(same)
  (same.call(-1, 0) ? 0 : 1) | (same.call(0, -1) ? 0 : 2) |
    (same.call(1, 0) ? 0 : 4) | (same.call(0, 1) ? 0 : 8)
end

#--- event command builder -----------------------------------------------------
class EventList
  attr_reader :list
  def initialize; @list = []; @indent = 0; end
  def cmd(code, params = []); @list << RPG::EventCommand.new(code, @indent, params); self; end
  def text(*lines); cmd(101, ["", 0, 0, 2]); lines.each { |l| cmd(401, [l]) }; self; end
  def script(code)
    lines = code.split("\n")
    cmd(355, [lines.shift])
    lines.each { |l| cmd(655, [l]) }
    self
  end
  def block; @indent += 1; yield; cmd(0); @indent -= 1; end
  def if_script(cond, otherwise = nil, &yes)
    cmd(111, [12, cond])
    block(&yes)
    if otherwise
      cmd(411)
      block(&otherwise)
    end
    cmd(412)
  end
  def if_item(item_id, otherwise = nil, &yes)
    cmd(111, [8, item_id])
    block(&yes)
    if otherwise
      cmd(411)
      block(&otherwise)
    end
    cmd(412)
  end
  # The last choice doubles as cancel.
  def choices(names)
    cmd(102, [names, names.size])
    names.each_with_index { |n, i| cmd(402, [i, n]); block { yield i } }
    cmd(404)
  end
  # Battle that can be lost (no game over). troop: id, or [:var, id].
  # Pass escape (a lambda) to allow running away.
  def battle(troop, win, lose, escape = nil)
    by_var = troop.is_a?(Array)
    cmd(301, [by_var ? 1 : 0, by_var ? troop[1] : troop, !!escape, true])
    cmd(601); block(&win)
    if escape
      cmd(602); block(&escape)
    end
    cmd(603); block(&lose)
    cmd(604)
  end
  def recover_all; cmd(314, [0, 0]); end
  def gold(n); cmd(125, [0, 0, n]); end
  def item(id, n = 1); cmd(126, [id, n >= 0 ? 0 : 1, 0, n.abs]); end
  def self_switch(ch = "A", on = true); cmd(123, [ch, on ? 0 : 1]); end
  def se(name, vol = 80, pitch = 100); cmd(250, [RPG::SE.new(name, vol, pitch)]); end
  def wait(frames); cmd(230, [frames]); end
  def tint(r, g, b, gray, frames, wait = true); cmd(223, [Tone.new(r, g, b, gray), frames, wait]); end
  def name_input(actor_id, max_chars); cmd(303, [actor_id, max_chars]); end
  def transfer(map, x, y, dir = 2, fade = 0); cmd(201, [0, map, x, y, dir, fade]); end
  # Move route for a character (-1 player, 0 this event). steps: [[code, params], ...]
  def route(char, steps, wait = true, skippable = false)
    mr = RPG::MoveRoute.new
    mr.repeat, mr.skippable, mr.wait = false, skippable, wait
    mr.list = steps.map { |c, p| RPG::MoveCommand.new(c, p || []) } + [RPG::MoveCommand.new(0, [])]
    cmd(205, [char, mr])
  end
  def finish; @list << RPG::EventCommand.new(0, 0, []); @list; end
end

# Fills an event page. opts: :char, :index, :dir, :pattern, :step, :fix, :walk,
# :priority (0 below, 1 same, 2 above; default 1), :trigger (0 action, 1 player
# touch, 2 event touch, 3 autorun), :move (0 fixed, 1 random), :speed, :freq,
# :self_switch ("A".."D" condition), :item (item id condition), :switch (switch id condition).
def fill_page(pg, opts)
  pg.priority_type = opts.fetch(:priority, 1)
  pg.trigger = opts[:trigger] || 0
  if opts[:char]
    pg.graphic.character_name = opts[:char]
    pg.graphic.character_index = opts[:index] || 0
    pg.graphic.direction = opts[:dir] || 2
    pg.graphic.pattern = opts[:pattern] || 1
  end
  pg.step_anime = !!opts[:step]
  pg.direction_fix = !!opts[:fix]
  pg.walk_anime = opts.fetch(:walk, true)
  pg.move_type = opts[:move] || 0
  pg.move_speed = opts[:speed] || 3
  pg.move_frequency = opts[:freq] || 3
  if opts[:self_switch]
    pg.condition.self_switch_valid = true
    pg.condition.self_switch_ch = opts[:self_switch]
  end
  if opts[:switch]
    pg.condition.switch1_valid = true
    pg.condition.switch1_id = opts[:switch]
  end
  if opts[:item]
    pg.condition.item_valid = true
    pg.condition.item_id = opts[:item]
  end
  el = EventList.new
  yield el if block_given?
  pg.list = el.finish
  pg
end

def make_event(id, name, x, y, opts = {}, &blk)
  e = RPG::Event.new(x, y)
  e.id, e.name = id, name
  fill_page(e.pages[0], opts, &blk)
  e
end

# Adds a page (later pages win when their conditions hold).
def add_page(event, opts = {}, &blk)
  pg = RPG::Event::Page.new
  fill_page(pg, opts, &blk)
  event.pages << pg
  pg
end

# Contract target (systems/contracts.rb): hidden until the contract's switch is ON,
# touch to fight. Win: counts the kill and stays gone (self switch A). Run: step back.
# opts: :switch :key :troop :char :index :wander :flyer, :lose (proc(el): wake
# somewhere), :win (optional proc(el), after the kill is counted).
def contract_enemy(id, name, x, y, opts)
  e = make_event(id, name, x, y, :priority => 0)
  add_page(e, :switch => opts[:switch], :char => opts[:char], :index => opts[:index] || 0, :trigger => 2,
           :step => opts[:flyer], :move => opts[:wander] ? 1 : 0) do |el|
    el.battle(opts[:troop],
      lambda {
        el.script("DF::Contracts.kill(#{opts[:key].inspect})")
        opts[:win].call(el) if opts[:win]
        el.self_switch("A")
      },
      lambda { opts[:lose].call(el) },
      lambda { el.route(-1, [[13]], true, true) })
  end
  add_page(e, :self_switch => "A", :priority => 0)
  e
end

#--- database slots ------------------------------------------------------------
# Slot holding an entry with this name, else the first blank one, else a new one.
def db_slot(list, name)
  (1...list.size).find { |k| list[k] && list[k].name == name } ||
    (1...list.size).find { |k| list[k].nil? || list[k].name.empty? } || list.size
end

# Troop tname with one enemy (found by name, from slot 25 up: the Daggerfall
# monsters and later). Keeps troops 1-25 for the tier troops. Returns its id.
def solo_troop(troops, enemies, tname, ename)
  eid = (25...enemies.size).find { |k| enemies[k] && enemies[k].name == ename } or raise "no enemy #{ename}"
  id = db_slot(troops, tname)
  id = troops.size if id <= 25 && !(troops[id] && troops[id].name == tname)
  tpl = troops[13] && troops[13].members[0]      # position of a lone front-view enemy
  t = RPG::Troop.new
  t.id, t.name = id, tname
  m = RPG::Troop::Member.new
  m.enemy_id = eid
  m.x, m.y = tpl ? [tpl.x, tpl.y] : [272, 252]
  t.members = [m]
  troops[id] = t
  id
end

#--- backups -------------------------------------------------------------------
# Copies each file to backups/<name>.<tag>.rvdata2 once (keeps the first, untouched copy).
def backup_once(files, tag)
  Dir.mkdir("backups") unless File.directory?("backups")
  files.each do |f|
    dest = "backups/#{File.basename(f, '.rvdata2')}.#{tag}.rvdata2"
    next if File.exist?(dest) || !File.exist?(f)
    File.open(dest, "wb") { |o| o.write(File.binread(f)) }
  end
end

#--- shop stock builders (used by the city generators) -------------------------
# All item names must exist (tools/data/make_items.rb builds the material ladder).
# find_id is the generator's lambda, which raises on a missing name.
SMITHY_MELEE   = %w(Dagger Wakazashi Shortsword Longsword Broadsword Claymore
                    Axe Battleaxe Mace Warhammer)
SMITHY_SHIELDS = ["Buckler", "Round Shield", "Tower Shield"]

# A smithy's stock: every melee weapon in each material of wmats, helm + cuirass
# in each of amats, and the three shields in each of smats. Returns a goods list
# ([[:weapon|:armor, id], ...]) for shop().
def forge_goods(weapons, armors, find_id, wmats, amats, smats)
  g = []
  wmats.each { |m| SMITHY_MELEE.each   { |t| g << [:weapon, find_id.call(weapons, "#{m} #{t}")] } }
  amats.each { |m| %w(Helm Cuirass).each { |p| g << [:armor,  find_id.call(armors,  "#{m} #{p}")] } }
  smats.each { |m| SMITHY_SHIELDS.each { |s| g << [:armor,  find_id.call(armors,  "#{m} #{s}")] } }
  g
end

# A general store's weapon stock: a Staff and a Bow in each material of mats.
def ranged_goods(weapons, find_id, mats)
  mats.map { |m| [:weapon, find_id.call(weapons, "#{m} Staff")] } +
    mats.map { |m| [:weapon, find_id.call(weapons, "#{m} Bow")] }
end

#--- passability (same rules as Game_Map#check_passage) ------------------------
# bit: 0x01 down, 0x02 left, 0x04 right, 0x08 up.
def tile_passable?(map, flags, x, y, bit)
  [2, 1, 0].each do |z|
    t = map.data[x, y, z]
    f = flags[t]
    next if f & 0x10 != 0           # star: no effect on passage
    return f & bit == 0
  end
  false
end

# Flood fill from [x, y] over tiles; blocked: Proc(x, y) -> true for event-blocked tiles.
def reachable_from(map, flags, sx, sy, blocked)
  dirs = [[0, 1, 0x01, 0x08], [-1, 0, 0x02, 0x04], [1, 0, 0x04, 0x02], [0, -1, 0x08, 0x01]]
  seen = { [sx, sy] => true }
  queue = [[sx, sy]]
  until queue.empty?
    x, y = queue.shift
    dirs.each do |dx, dy, out_bit, in_bit|
      nx, ny = x + dx, y + dy
      next if nx < 0 || ny < 0 || nx >= map.width || ny >= map.height || seen[[nx, ny]]
      next unless tile_passable?(map, flags, x, y, out_bit) && tile_passable?(map, flags, nx, ny, in_bit)
      next if blocked.call(nx, ny)
      seen[[nx, ny]] = true
      queue << [nx, ny]
    end
  end
  seen
end

#--- ASCII plans -------------------------------------------------------------------
# Paints a plan (array of strings) into map layers 0-2 and returns what it parsed.
# spec:
#   :floors => { "." => [tile, style] }   tile: an id, or [:auto, kind] for a floor autotile
#                                          (shape joins the same char). Listed first wins ties.
#   :water  => { "~" => [kind, style] }   impassable autotile; open ground for wall faces
#   :walls  => { style => [top_kind, face_kind, face_height] }
#   :decor  => { "b" => spec }            on top of the floor under it:
#                 id                       layer 2
#                 [:tall, top, bottom]     2 tiles: top one above (y - 1), layer 2
#                 [:wide, left, right]     2 tiles: right one at x + 1, layer 2
#                 [:big, tl, tr, bl, br]   2x2 tiles anchored bottom-left, layer 2
#                 [:auto1, kind]           layer-1 autotile joining the same char (tables, counters)
#   :blank  => " "                         left empty (tile 0, black, impassable)
#   :pad    => "#"                         short rows are padded with this (or the row's last char if water)
# "#" is rock/wall: tops and faces are worked out from the open ground around it.
# Upper-case letters are event spots; they and decor take the floor most of their neighbours have.
# Returns a Hash: :grid, :floor (char or nil per cell), :style, :face, :pos (letter => [x, y]),
# :open (lambda x, y).
def paint_plan(map, plan, spec)
  w, h = map.width, map.height
  floors, water = spec[:floors], spec[:water] || {}
  decor, blank = spec[:decor] || {}, spec[:blank]
  grid = plan.map do |row|
    pad = water[row[-1, 1]] ? row[-1, 1] : (spec[:pad] || "#")
    (row + pad * w)[0, w].chars.to_a
  end
  grid += [[spec[:pad] || "#"] * w] * (h - grid.size) if grid.size < h
  inside = lambda { |x, y| x >= 0 && y >= 0 && x < w && y < h }
  floor = Array.new(h) { Array.new(w) }
  h.times do |y|
    w.times do |x|
      ch = grid[y][x]
      floor[y][x] = if floors[ch] then ch
                    elsif ch =~ /[A-Z]/ || decor[ch]
                      n = [[1, 0], [-1, 0], [0, 1], [0, -1]].map { |dx, dy| inside.call(x + dx, y + dy) ? grid[y + dy][x + dx] : nil }
                      n = n.select { |c| floors[c] }
                      floors.keys.max_by { |k| [n.count(k), -floors.keys.index(k)] }
                    end
    end
  end
  open = lambda { |x, y| inside.call(x, y) && (floor[y][x] || water[grid[y][x]]) }
  is_wall = lambda { |x, y| inside.call(x, y) && !open.call(x, y) && grid[y][x] != blank }

  # Wall style: the nearest open cell's.
  style = Array.new(h) { Array.new(w) }
  queue = []
  h.times do |y|
    w.times do |x|
      next unless open.call(x, y)
      style[y][x] = floor[y][x] ? floors[floor[y][x]][1] : water[grid[y][x]][1]
      queue << [x, y]
    end
  end
  until queue.empty?
    x, y = queue.shift
    [[1, 0], [-1, 0], [0, 1], [0, -1]].each do |dx, dy|
      nx, ny = x + dx, y + dy
      next unless is_wall.call(nx, ny) && !style[ny][nx]
      style[ny][nx] = style[y][x]
      queue << [nx, ny]
    end
  end

  # Faces: wall right above open ground, as tall as the style says.
  face = Array.new(h) { Array.new(w, false) }
  (h - 1).downto(0) do |y|
    w.times do |x|
      next unless is_wall.call(x, y)
      if open.call(x, y + 1)
        face[y][x] = style[y + 1][x]
      elsif inside.call(x, y + 1) && (fs = face[y + 1][x])
        below, yy = 0, y + 1                        # face cells already below this one
        below, yy = below + 1, yy + 1 while inside.call(x, yy) && face[yy][x]
        face[y][x] = fs if below < spec[:walls][fs][2] && open.call(x, yy)
      end
    end
  end
  top = lambda { |x, y| !inside.call(x, y) || (is_wall.call(x, y) && !face[y][x]) }

  h.times do |y|
    w.times do |x|
      ch = grid[y][x]
      if (kind = water[ch])
        map.data[x, y, 0] = autotile_id(kind[0], floor_shape(lambda { |dx, dy| !inside.call(x + dx, y + dy) || grid[y + dy][x + dx] == ch }))
      elsif (f = floor[y][x])
        tile = floors[f][0]
        map.data[x, y, 0] = tile.is_a?(Array) ?
          autotile_id(tile[1], floor_shape(lambda { |dx, dy| !inside.call(x + dx, y + dy) || floor[y + dy][x + dx] == f })) : tile
      elsif face[y][x]
        same = lambda { |dx, dy| inside.call(x + dx, y + dy) && face[y + dy][x + dx] }
        map.data[x, y, 0] = autotile_id(spec[:walls][face[y][x]][1], wall_shape(same))
      elsif is_wall.call(x, y)
        map.data[x, y, 0] = autotile_id(spec[:walls][style[y][x]][0], floor_shape(lambda { |dx, dy| top.call(x + dx, y + dy) }))
      end
      d = decor[ch]
      next unless d
      if d.is_a?(Integer) then map.data[x, y, 2] = d
      elsif d[0] == :tall then map.data[x, y - 1, 2] = d[1]; map.data[x, y, 2] = d[2]
      elsif d[0] == :wide then map.data[x, y, 2] = d[1]; map.data[x + 1, y, 2] = d[2]
      elsif d[0] == :big                            # 2x2, anchored bottom-left: [:big, tl, tr, bl, br]
        map.data[x, y - 1, 2], map.data[x + 1, y - 1, 2], map.data[x, y, 2], map.data[x + 1, y, 2] = d[1], d[2], d[3], d[4]
      elsif d[0] == :auto1
        map.data[x, y, 1] = autotile_id(d[1], floor_shape(lambda { |dx, dy| inside.call(x + dx, y + dy) && grid[y + dy][x + dx] == ch }))
      end
    end
  end
  pos = {}
  h.times { |y| w.times { |x| pos[grid[y][x]] = [x, y] if grid[y][x] =~ /[A-Z]/ } }
  { :grid => grid, :floor => floor, :style => style, :face => face, :pos => pos, :open => open }
end

# Checks a painted plan: every event reachable from start (an adjacent tile, or its own
# tile for below-priority touch events), every walkable floor reached, nothing outside the
# floor reachable. passthrough: event positions to treat as walkable (enemies, gates).
# extra_blocked: furniture tiles that aren't decor chars. Returns a list of problems.
def check_plan(map, plan, events, start, passthrough = [], extra_blocked = [])
  flags = load_data("Data/Tilesets.rvdata2")[map.tileset_id].flags
  blocking = events.select { |e| e.pages[0].priority_type == 1 }.map { |e| [e.x, e.y] } - passthrough
  seen = reachable_from(map, flags, start[0], start[1], lambda { |x, y| blocking.include?([x, y]) })
  problems = []
  events.each do |e|
    spots = [[e.x, e.y]] + [[1, 0], [-1, 0], [0, 1], [0, -1]].map { |dx, dy| [e.x + dx, e.y + dy] }
    spots = [[e.x, e.y]] if e.pages[0].priority_type == 0 && e.pages[0].trigger != 0
    problems << "#{e.name} at (#{e.x},#{e.y}) unreachable" unless spots.any? { |s| seen[s] }
  end
  unseen = []
  map.height.times do |y|
    map.width.times do |x|
      next unless plan[:floor][y][x] && !blocking.include?([x, y]) && !extra_blocked.include?([x, y])
      next unless tile_passable?(map, flags, x, y, 0x0f) || [0x01, 0x02, 0x04, 0x08].any? { |b| tile_passable?(map, flags, x, y, b) }
      unseen << [x, y] unless seen[[x, y]]
    end
  end
  problems << "#{unseen.size} floor tiles unreachable: #{unseen.first(8).inspect}" unless unseen.empty?
  leaks = seen.keys.reject { |x, y| plan[:floor][y][x] }
  problems << "can walk onto walls/water at #{leaks.first(8).inspect}" unless leaks.empty?
  problems
end
