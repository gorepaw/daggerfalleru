# Adds the drivable boat that crosses the Iliac Bay. The bay separates the High
# Rock continent (Daggerfall) from Sentinel's landmass and the Isle of Balfiera;
# you cross it by steering the ship yourself (no fast travel) once the main
# quest sends you on from the Daggerfall court (stage :aubki_nulfaga).
#
# The ship uses the default RTP vehicle graphic. It is left unplaced until then;
# a parallel overworld event puts it in the Daggerfall harbour when the stage is
# reached, with a one-time notice. Board it from the quay and sail freely.
#
# Run AFTER make_overworld.rb + paint_overworld_land.rb + carve_overworld_roads.rb.
# Idempotent (rebuilds the harbour event, clears any old dock events).
#   bash tools/datatool.sh tools/data/make_boat.rb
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
eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")

ow = $data_mapinfos.keys.find { |k| $data_mapinfos[k].name == "WorldMap2" }
$game_map.setup(ow)

# Harbour: a ship-passable sea tile next to the Daggerfall quay (land), so you
# can board from the quay and sail off.
HARBOUR = [65, 73]   # ship sits here; quay is the land tile [65,72] just north
unless !($game_map.passable?(HARBOUR[0], HARBOUR[1], 2)) && $game_map.ship_passable?(*HARBOUR)
  L.log("WARN: harbour tile #{HARBOUR.inspect} is not open sea (ship_passable=#{$game_map.ship_passable?(*HARBOUR)})")
end

ow_map = load_data(sprintf("Data/Map%03d.rvdata2", ow))

# Clear the old dock-transfer events (superseded by the drivable boat).
removed = []
ow_map.events.keys.each do |id|
  n = ow_map.events[id].name
  if ["OW: Daggerfall Docks", "OW: Balfiera Docks", "OW: Sentinel Docks"].include?(n)
    ow_map.events.delete(id); removed << n
  end
end
L.log("removed old dock events: #{removed.inspect}") unless removed.empty?

# Parallel event that berths the ship in the harbour once Act 1 sends you on.
name = "SYS: Boat arrival"
ev = ow_map.events.values.find { |e| e.name == name }
unless ev
  eid = (ow_map.events.keys.max || 0) + 1
  ev = RPG::Event.new(1, 1); ev.id = eid; ev.name = name
  ow_map.events[eid] = ev
end
ev.x, ev.y = 1, 1
ev.pages = []

# page 1: waits for the stage, berths the ship, says so, flips self-switch A
pg1 = RPG::Event::Page.new
pg1.trigger = 4               # parallel process
el = EventList.new
el.if_script("DF::MainQuest.past?(:aubki_nulfaga)") do
  el.script("$game_map.ship.set_location(#{ow}, #{HARBOUR[0]}, #{HARBOUR[1]})")
  el.text("Word of your errand has spread. A ship now lies", "at the Daggerfall quay to carry you across the bay.")
  el.self_switch("A", true)
end
pg1.list = el.finish
ev.pages << pg1

# page 2: once berthed (self-switch A), do nothing
pg2 = RPG::Event::Page.new
pg2.trigger = 4
pg2.condition.self_switch_valid = true
pg2.condition.self_switch_ch = "A"
pg2.list = [RPG::EventCommand.new(0, 0, [])]
ev.pages << pg2

save_data(ow_map, sprintf("Data/Map%03d.rvdata2", ow))
L.log("BOAT: ship berths at #{HARBOUR.inspect} on stage :aubki_nulfaga (quay [65,72]); saved Map#{sprintf('%03d', ow)}")
