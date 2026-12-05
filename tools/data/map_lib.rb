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
# :self_switch ("A".."D" condition), :item (item id condition).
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
