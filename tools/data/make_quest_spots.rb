# Places the quest-generator spot events (src/content/quest_spots.rb) on their
# maps, and makes the key items "Sealed Parcel" and "Recovered Goods".
# Run AFTER the dungeon and town generators and make_overworld.rb: those
# rebuild their maps without these events.  Rerunnable: replaces old QS:
# events.  Editor must be closed.
#   bash tools/datatool.sh tools/data/make_quest_spots.rb

eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")
L = DF::DataTool
QGEN = DF::QuestGen
QCFG = DF::QuestGenConfig

infos    = load_data("Data/MapInfos.rvdata2")
troops   = load_data("Data/Troops.rvdata2")
items    = load_data("Data/Items.rvdata2")
tilesets = load_data("Data/Tilesets.rvdata2")

find_map = lambda { |name| infos.keys.find { |k| infos[k].name == name } or raise "no map #{name}" }
find_troop = lambda { |name|
  (1...troops.size).find { |k| troops[k] && troops[k].name == name } or raise "no troop #{name}"
}

#--- key items -----------------------------------------------------------------
[[QCFG::PARCEL_ITEM, 230, "A parcel sealed with the Fighters Guild's wax."],
 [QCFG::GOODS_ITEM,  243, "Goods recovered for a guild contract."]].each do |name, icon, desc|
  id = db_slot(items, name)
  it = items[id] || RPG::Item.new
  it.id, it.name, it.icon_index, it.description = id, name, icon, desc
  it.itype_id = 2
  it.price, it.consumable, it.occasion = 0, false, 3
  items[id] = it
  L.log("item #{id}: #{name}")
end
backup_once(["Data/Items.rvdata2"], "before-quest-spots")
save_data(items, "Data/Items.rvdata2")

#--- defeat: wake in Gothway's temple (same as the other dungeons) -------------
temple_id = find_map.call("Gothway Temple of Arkay")
temple = load_data(sprintf("Data/Map%03d.rvdata2", temple_id))
texit = temple.events.values.find { |e| e.name == "GG: Exit" } or raise "temple has no exit"
lose = lambda do |el|
  el.recover_all
  el.text("Darkness takes you.")
  el.text("You wake in the Temple of Arkay, battered", "but alive. Someone found you on the road.")
  el.transfer(temple_id, texit.x, texit.y - 2, 8, 0)
end

#--- placement ---------------------------------------------------------------------
# Nearest tile to the hint that is open floor reachable from the map's exit,
# at least 2 tiles from every other event and 4 from the exit.
def free_spot(map, flags, hint, name)
  exit_ev = map.events.values.find { |e| e.name =~ /Exit/ } or raise "#{name}: map has no Exit event"
  reach = reachable_from(map, flags, exit_ev.x, exit_ev.y, lambda { |x, y| false })
  others = map.events.values.reject { |e| e.name.start_with?("QS: ") }
  cands = reach.keys.select do |x, y|
    tile_passable?(map, flags, x, y, 0x0f) &&
      (x - exit_ev.x).abs + (y - exit_ev.y).abs >= 4 &&
      others.all? { |e| [(e.x - x).abs, (e.y - y).abs].max >= 2 }
  end
  raise "#{name}: no free floor tile" if cands.empty?
  cands.min_by { |x, y| [(x - hint[0]) ** 2 + (y - hint[1]) ** 2, y, x] }
end

def spot_event(id, spot, x, y, troop, lose)
  e = make_event(id, spot[:event_name], x, y, :priority => 0)
  key = spot[:key].inspect
  case spot[:kind]
  when :slay
    add_page(e, :switch => spot[:switch], :char => spot[:char], :index => spot[:index] || 0,
             :trigger => 2, :move => spot[:wander] ? 1 : 0) do |el|
      el.battle(troop,
        lambda { el.script("DF::QuestGen.spot_kill(#{key})"); el.self_switch("A") },
        lambda { lose.call(el) },
        lambda { el.route(-1, [[13]], true, true) })
    end
    add_page(e, :self_switch => "A", :priority => 0)
  when :fetch
    chest = { :char => "!Chest", :index => 0, :dir => 8, :pattern => 0, :walk => false }
    add_page(e, chest.merge(:switch => spot[:switch])) do |el|
      el.se("Chest1")
      el.script("df_qgen_spot(#{key})")
    end
    add_page(e, chest.merge(:switch => spot[:switch], :self_switch => "A")) do |el|
      el.text("The chest is empty.")
    end
  when :rescue, :escort
    add_page(e, :switch => spot[:switch], :char => spot[:char], :index => spot[:index] || 0,
             :dir => 2, :walk => false) do |el|
      el.script("df_qgen_spot(#{key})")
    end
    add_page(e, :self_switch => "A", :priority => 0)
  when :deliver
    add_page(e, :switch => spot[:switch], :char => spot[:char], :index => spot[:index] || 0, :dir => 2) do |el|
      el.script("df_qgen_spot(#{key})")
    end
    add_page(e, :switch => spot[:switch], :self_switch => "A",
             :char => spot[:char], :index => spot[:index] || 0, :dir => 2) do |el|
      el.text("\"Safe roads, friend. Off with you now.\"")
    end
  else
    raise "#{spot[:key]}: unknown kind #{spot[:kind].inspect}"
  end
  e
end

switches = {}
count = 0
QGEN::PLACES.each_value do |place|
  map_id = find_map.call(place[:map])
  path = sprintf("Data/Map%03d.rvdata2", map_id)
  backup_once([path], "before-quest-spots")
  map = load_data(path)
  flags = tilesets[map.tileset_id].flags
  map.events.delete_if { |_, e| e.name.start_with?("QS: ") }
  L.log("--- #{place[:map]} (tier #{place[:tier]}) ---")
  place[:spots].each do |spot|
    raise "switch #{spot[:switch]} used twice" if switches[spot[:switch]]
    switches[spot[:switch]] = spot[:key]
    raise "#{spot[:key]}: event name must start with QS:" unless spot[:event_name].start_with?("QS: ")
    x, y = free_spot(map, flags, spot[:at], spot[:key])
    troop = spot[:kind] == :slay ? find_troop.call(spot[:troop]) : nil
    eid = (map.events.keys.max || 0) + 1
    map.events[eid] = spot_event(eid, spot, x, y, troop, lose)
    moved = [x, y] == spot[:at] ? "" : " (hint #{spot[:at].inspect})"
    L.log("  #{spot[:event_name]}: #{spot[:kind]} event #{eid} at (#{x},#{y})#{moved}, switch #{spot[:switch]}")
    count += 1
  end
  save_data(map, path)
end

L.log("quest spots placed: #{count} in #{QGEN::PLACES.size} places")
