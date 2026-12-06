# Writes the companion actors (DF::Companions::HIRELINGS and ::STORY) and places
# their inn events: a "sellswords" hire board and a standing merc in each city
# inn, the free story companions in their inns, and a light pass of idle
# townsfolk in the three capital city exteriors.
#
# Run AFTER the town/city generators and make_overworld.rb (they rebuild the inn
# and city maps). Rerunnable: rewrites the companion actors and replaces "CO: "
# events. Editor must be closed.
#   bash tools/datatool.sh tools/data/make_companions.rb

eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")
L = DF::DataTool
CO = DF::Companions

actors   = load_data("Data/Actors.rvdata2")
weapons  = load_data("Data/Weapons.rvdata2")
armors   = load_data("Data/Armors.rvdata2")
infos    = load_data("Data/MapInfos.rvdata2")
tilesets = load_data("Data/Tilesets.rvdata2")

find_map = lambda { |name| infos.keys.find { |k| infos[k].name == name } or raise "no map #{name}" }
w_id = lambda { |n| n && (w = weapons.find { |x| x && x.name == n }) && w.id }
a_obj = lambda { |n| n && armors.find { |x| x && x.name == n } }

#--- actors --------------------------------------------------------------------
# equips: [weapon, shield, head, body, accessory] — armor goes to its etype slot.
def build_equips(gear, w_id, a_obj)
  eq = [0, 0, 0, 0, 0]
  wn, hn, bn, sh = gear
  eq[0] = w_id.call(wn) || 0
  [hn, bn, sh].each do |n|
    ar = a_obj.call(n)
    eq[ar.etype_id] = ar.id if ar && ar.etype_id.between?(1, 4)
  end
  eq
end

def write_actor(actors, e, w_id, a_obj)
  gear = DF::Companions::GEAR[e[:class_name]] || [nil, nil, nil, nil]
  a = actors[e[:actor_id]] || RPG::Actor.new
  if a.name && !a.name.empty? && a.nickname != "companion"
    raise "actor slot #{e[:actor_id]} holds #{a.name.inspect}; not overwriting" unless a.name == e[:name]
  end
  a.id = e[:actor_id]
  a.name = e[:name]
  a.nickname = "companion"
  a.class_id = e[:class_id]
  a.initial_level = 1
  a.max_level = 99
  a.character_name = e[:gfx]
  a.character_index = e[:gidx]
  a.face_name = e[:gfx]
  a.face_index = e[:gidx]
  a.equips = build_equips(gear, w_id, a_obj)
  a.features = []
  a.note = "<companion: #{e[:key]}>\n#{e[:race]} #{e[:class_name]}. Premade companion; RTP graphics are placeholders."
  actors[e[:actor_id]] = a
  a
end

backup_once(["Data/Actors.rvdata2"], "before-companions")
(CO::HIRELINGS + CO::STORY + CO::ESCORTS).each { |e| write_actor(actors, e, w_id, a_obj) }
save_data(actors, "Data/Actors.rvdata2")
L.log("companion actors: #{CO::HIRELINGS.size} hirelings (#{DF::CompanionsConfig::FIRST_HIRELING_ACTOR}..), " \
      "#{CO::STORY.size} story (#{DF::CompanionsConfig::FIRST_STORY_ACTOR}..), #{CO::ESCORTS.size} escortees")

#--- inn / city placement ------------------------------------------------------
# n free passable floor tiles nearest a reference event (the innkeeper), spread
# at least 2 apart and not under any existing event.
def co_slots(map, flags, count)
  ref = map.events.values.find { |e| e.name =~ /Innkeeper/i } ||
        map.events.values.find { |e| e.name =~ /square|Guard|Crier/i } ||
        map.events.values.first
  rx, ry = ref ? [ref.x, ref.y] : [map.width / 2, map.height / 2]
  reach = reachable_from(map, flags, rx, ry, lambda { |x, y| false })
  occ = {}
  map.events.each_value { |e| occ[[e.x, e.y]] = true }
  cands = reach.keys.select { |x, y| tile_passable?(map, flags, x, y, 0x0f) && !occ[[x, y]] }
  cands = cands.sort_by { |x, y| (x - rx) ** 2 + (y - ry) ** 2 }
  [2, 1, 0].each do |spread|
    chosen = []
    cands.each do |x, y|
      next if chosen.any? { |cx, cy| (cx - x).abs + (cy - y).abs <= spread && spread > 0 }
      chosen << [x, y]
      break if chosen.size >= count
    end
    return chosen if chosen.size >= count
  end
  raise "need #{count} free inn tiles, only #{cands.size} open near (#{rx},#{ry})"
end

# Largest walkable region of a map: scan every tile, flood each unseen open one,
# keep the biggest component. No event anchor needed (city exteriors vary).
def open_region(map, flags)
  best = {}
  seen = {}
  map.height.times do |y|
    map.width.times do |x|
      next if seen[[x, y]] || !tile_passable?(map, flags, x, y, 0x0f)
      r = reachable_from(map, flags, x, y, lambda { |a, b| false })
      r.each_key { |k| seen[k] = true }
      best = r if r.size > best.size
    end
  end
  best
end

# count free passable tiles spread across a map's walkable region.
def scatter_slots(map, flags, count)
  reach = open_region(map, flags)
  occ = {}
  map.events.each_value { |e| occ[[e.x, e.y]] = true }
  cands = reach.keys.select { |x, y| tile_passable?(map, flags, x, y, 0x0f) && !occ[[x, y]] }
  cx = cands.empty? ? 0 : cands.map { |x, _| x }.inject(:+) / cands.size
  cy = cands.empty? ? 0 : cands.map { |_, y| y }.inject(:+) / cands.size
  cands = cands.sort_by { |x, y| -((x - cx) ** 2 + (y - cy) ** 2) }   # outermost first, to spread
  [6, 3, 1, 0].each do |spread|
    chosen = []
    cands.each do |x, y|
      next if chosen.any? { |ax, ay| (ax - x).abs + (ay - y).abs <= spread && spread > 0 }
      chosen << [x, y]
      break if chosen.size >= count
    end
    return chosen if chosen.size >= count
  end
  raise "need #{count} open city tiles, only #{cands.size} found"
end

def recruiter_event(id, name, x, y, gfx, gidx, call)
  e = make_event(id, name, x, y, :char => gfx, :index => gidx, :dir => 2, :fix => true, :trigger => 0) do |el|
    el.script(call)
  end
  add_page(e, :self_switch => "A", :priority => 0)   # gone once recruited
  e
end

# City inn => its city key; the board sits here, plus one standing merc.
INN_CITY = { "Gothway Inn" => "gothway", "Daggerfall Inn" => "daggerfall",
             "Sentinel Inn" => "sentinel", "Wayrest Inn" => "wayrest" }

placed = 0
INN_CITY.each do |inn_name, city|
  map_id = find_map.call(inn_name)
  path = sprintf("Data/Map%03d.rvdata2", map_id)
  backup_once([path], "before-companions")
  map = load_data(path)
  flags = tilesets[map.tileset_id].flags
  map.events.delete_if { |_, e| e.name.start_with?("CO: ") }

  standing = CO::HIRELINGS.find { |e| e[:city] == city && e[:standing] }
  story    = CO::STORY.select { |e| e[:inn] == inn_name }
  need = 1 + (standing ? 1 : 0) + story.size
  slots = co_slots(map, flags, need)
  nid = (map.events.keys.max || 0)

  bx, by = slots.shift
  nid += 1
  map.events[nid] = recruiter_event(nid, "CO: Mercenary captain", bx, by, "People4", 6,
                                     "df_hire_board(#{city.inspect})")
  placed += 1
  L.log("--- #{inn_name} (#{city}) ---")
  L.log("  board 'CO: Mercenary captain' event #{nid} at (#{bx},#{by})")

  if standing
    sx, sy = slots.shift
    nid += 1
    map.events[nid] = recruiter_event(nid, "CO: #{standing[:name]}", sx, sy,
                                      standing[:gfx], standing[:gidx], "df_recruit(#{standing[:key].inspect})")
    placed += 1
    L.log("  standing #{standing[:name]} (#{standing[:class_name]}) event #{nid} at (#{sx},#{sy})")
  end

  story.each do |e|
    ex, ey = slots.shift
    nid += 1
    map.events[nid] = recruiter_event(nid, "CO: #{e[:name]}", ex, ey, e[:gfx], e[:gidx],
                                      "df_companion(#{e[:key].inspect})")
    placed += 1
    L.log("  story #{e[:name]} (#{e[:class_name]}, gate #{e[:gate]}) event #{nid} at (#{ex},#{ey})")
  end

  save_data(map, path)
end

#--- light city-life pass (three capital exteriors) ----------------------------
COMMONERS = {
  "Daggerfall City" => [
    ["A cobbler nods as you pass.", "\"Mind the castle guard. They don't like loiterers.\""],
    ["\"Sellswords drink at the inn,\" a woman says.", "\"If you need hands for the road, that's where you'll find them.\""],
    ["\"King Gothryd's men are everywhere lately.\"", "\"Something's got the court rattled.\""],
  ],
  "Sentinel City" => [
    ["A dockhand wipes his brow.", "\"Hot enough for you? Wait till you cross the Alik'r.\""],
    ["\"Looking for company on the road?\"", "\"The inn's full of folk who hire out. Healers too.\""],
    ["\"Queen Akorithi keeps her own counsel.\"", "\"Wise, in times like these.\""],
  ],
  "Wayrest City" => [
    ["A merchant counts coin without looking up.", "\"Wayrest trades with everyone. That's the trick of it.\""],
    ["\"If you're hiring, try the inn,\" a guard offers.", "\"Quiet sorts drink there. The useful kind.\""],
    ["\"They say the dead walk near Daggerfall.\"", "\"Rumor. Probably.\""],
  ],
}

COMMONER_GFX = [["People1", 0], ["People2", 3], ["People3", 5], ["Actor3", 4]]
cp = 0
COMMONERS.each do |city_name, lines|
  map_id = find_map.call(city_name)
  path = sprintf("Data/Map%03d.rvdata2", map_id)
  backup_once([path], "before-companions")
  map = load_data(path)
  flags = tilesets[map.tileset_id].flags
  map.events.delete_if { |_, e| e.name.start_with?("CO: ") }
  slots = scatter_slots(map, flags, lines.size)
  nid = (map.events.keys.max || 0)
  lines.each_with_index do |ls, i|
    x, y = slots[i]
    gfx, gi = COMMONER_GFX[i % COMMONER_GFX.size]
    nid += 1
    map.events[nid] = make_event(nid, "CO: Townsfolk", x, y, :char => gfx, :index => gi,
                                 :dir => 2, :move => 1, :freq => 3, :trigger => 0) do |el|
      el.text(*ls)
    end
    cp += 1
  end
  save_data(map, path)
  L.log("city life: #{lines.size} townsfolk in #{city_name}")
end

L.log("companions placed: #{placed} inn events, #{cp} townsfolk")
