# Wires overworld entrances for Gothway Garden and Privateer's Hold.
# Run AFTER make_gothway.rb and make_privateers_hold.rb (needs their maps).
# Modifies:
#   Map007 (overworld) — adds/updates entrance events
#   Map003 (Privateer's Hold) — exit stairs → overworld
#   Map005 (Gothway Garden town) — west road → overworld
#   Map014 (Gothway Orchard) — east road → overworld
# Rerunnable. Editor must be closed.
#   bash tools/datatool.sh tools/data/make_overworld.rb

eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")
L = DF::DataTool

infos = load_data("Data/MapInfos.rvdata2")
find_map = lambda { |name| infos.keys.find { |k| infos[k].name == name } or raise "no map #{name}" }

OW_ID      = find_map.call("WorldMap2")
HOLD_ID    = find_map.call("Privateer's Hold")
TOWN_ID    = find_map.call("Gothway Garden")
ORCHARD_ID = find_map.call("Gothway Orchard")

# Overworld coordinates (near Daggerfall coast)
HOLD_OW    = [35, 50]   # existing event 20
TOWN_OW    = [37, 50]   # 2 tiles east of hold
ORCHARD_OW = [39, 50]   # 2 more tiles east (hills)

# Arrival spots inside the locations
TOWN_ARRIVAL = [5, 18]  # west gate, facing east
HOLD_ENTRANCE = [17, 40] # the starting cave position

ow = load_data(sprintf("Data/Map%03d.rvdata2", OW_ID))
backup_once(["Data/MapInfos.rvdata2",
             sprintf("Data/Map%03d.rvdata2", OW_ID),
             sprintf("Data/Map%03d.rvdata2", HOLD_ID),
             sprintf("Data/Map%03d.rvdata2", TOWN_ID),
             sprintf("Data/Map%03d.rvdata2", ORCHARD_ID)], "before-overworld-wiring")

#--- overworld entrance events ------------------------------------------------

# Replace event 20 (Privateer's Hold marker) with a working entrance.
hold_ev = ow.events[20]
raise "no event 20 on overworld" unless hold_ev
hold_ev.pages = []
pg = RPG::Event::Page.new
pg.trigger = 0  # action button
pg.graphic.character_name = "!Door2"
pg.graphic.character_index = 0
pg.graphic.direction = 2
pg.priority_type = 1  # same as characters
el = EventList.new
el.text("The sea caves of Privateer's Hold.", "A dark stairway leads underground.")
el.choices(["Enter", "Leave"]) do |i|
  next unless i == 0
  el.se("Open1")
  el.transfer(HOLD_ID, HOLD_ENTRANCE[0], HOLD_ENTRANCE[1], 8, 0)
end
pg.list = el.list
hold_ev.pages << pg

# Add or replace Gothway Garden entrance event.
town_ev = ow.events.values.find { |e| e.name == "OW: Gothway Garden" }
unless town_ev
  eid = (ow.events.keys.max || 0) + 1
  town_ev = RPG::Event.new(TOWN_OW[0], TOWN_OW[1])
  town_ev.id = eid
  town_ev.name = "OW: Gothway Garden"
  ow.events[eid] = town_ev
end
town_ev.x, town_ev.y = TOWN_OW[0], TOWN_OW[1]
town_ev.pages = []
pg = RPG::Event::Page.new
pg.trigger = 0  # action button
pg.graphic.character_name = "!Other1"
pg.graphic.character_index = 7
pg.graphic.direction = 2
pg.priority_type = 1
el = EventList.new
el.text("The walled hamlet of Gothway Garden.", "Smoke rises from the inn chimney.")
el.choices(["Enter", "Walk on"]) do |i|
  next unless i == 0
  el.se("Open1")
  el.transfer(TOWN_ID, TOWN_ARRIVAL[0], TOWN_ARRIVAL[1], 6, 0)
end
pg.list = el.list
town_ev.pages << pg

save_data(ow, sprintf("Data/Map%03d.rvdata2", OW_ID))
L.log("overworld: hold event #{hold_ev.id} at #{HOLD_OW.inspect}, town event #{town_ev.id} at #{TOWN_OW.inspect}")

#--- Privateer's Hold: exit stairs → overworld --------------------------------
hold = load_data(sprintf("Data/Map%03d.rvdata2", HOLD_ID))
exit_ev = hold.events.values.find { |e| e.name == "PH: Exit stairs" }
raise "no exit stairs in hold" unless exit_ev

# The exit event has at least one page; find the transfer command and patch it.
exit_ev.pages.each do |page|
  page.list.each do |cmd|
    next unless cmd.code == 201  # Transfer Player
    # Was: transfer to town. Now: transfer to overworld south of hold marker.
    cmd.parameters = [0, OW_ID, HOLD_OW[0], HOLD_OW[1] + 1, 2, 0]
  end
end
# Remove the story text about Gothway Garden (it now goes to overworld).
exit_ev.pages.each do |page|
  page.list.reject! { |cmd|
    (cmd.code == 101 || cmd.code == 401) &&
      cmd.parameters.any? { |p| p.is_a?(String) && p.include?("walled town") }
  }
end
save_data(hold, sprintf("Data/Map%03d.rvdata2", HOLD_ID))
L.log("hold: exit stairs now go to overworld (#{HOLD_OW[0]},#{HOLD_OW[1] + 1})")

#--- Gothway Garden: west road → overworld ------------------------------------
town = load_data(sprintf("Data/Map%03d.rvdata2", TOWN_ID))

# Find the west road event (the one with "road west" in its commands).
west_ev = town.events.values.find { |e|
  e.pages.any? { |pg2| pg2.list.any? { |c| c.code == 401 && c.parameters.any? { |p| p.is_a?(String) && p.include?("road west") } } }
}
if west_ev
  # Rebuild: simple "leave town?" with transfer to overworld.
  west_ev.pages = [RPG::Event::Page.new]
  pg = west_ev.pages[0]
  pg.trigger = 1  # player touch
  pg.priority_type = 0  # below
  el = EventList.new
  el.text("The road leads out into the coastal hills.")
  el.choices(["Leave town", "Stay"]) do |i|
    next unless i == 0
    el.se("Open1")
    el.transfer(OW_ID, TOWN_OW[0] - 1, TOWN_OW[1], 4, 0)
  end
  pg.list = el.list
  L.log("town: west road event #{west_ev.id} → overworld (#{TOWN_OW[0] - 1},#{TOWN_OW[1]})")
else
  L.log("WARNING: no west road event found in town")
end

save_data(town, sprintf("Data/Map%03d.rvdata2", TOWN_ID))

#--- Gothway Orchard: east road → overworld -----------------------------------
orchard = load_data(sprintf("Data/Map%03d.rvdata2", ORCHARD_ID))

east_ev = orchard.events.values.find { |e| e.name =~ /road east/i }
if east_ev
  east_ev.pages = [RPG::Event::Page.new]
  pg = east_ev.pages[0]
  pg.trigger = 1  # player touch
  pg.priority_type = 0
  el = EventList.new
  el.text("The road climbs east into the hills beyond the", "orchard.")
  el.choices(["Continue east", "Turn back"]) do |i|
    next unless i == 0
    el.transfer(OW_ID, ORCHARD_OW[0], ORCHARD_OW[1], 6, 0)
  end
  pg.list = el.list
  L.log("orchard: east road event #{east_ev.id} → overworld (#{ORCHARD_OW[0]},#{ORCHARD_OW[1]})")
else
  L.log("WARNING: no east road event found in orchard")
end

save_data(orchard, sprintf("Data/Map%03d.rvdata2", ORCHARD_ID))
