# Wires overworld entrances for all locations. Run AFTER their generators.
# Modifies:
#   Map007 (overworld) — adds/updates entrance events
#   Map003 (Privateer's Hold) — exit stairs → overworld
#   Map005 (Gothway Garden town) — west road → overworld
#   Map014 (Gothway Orchard) — east road → overworld
#   Shedungent, Sentinel City, Underking's Crypt, Wayrest City, Direnni Tower,
#   Orsinium, Scourg Barrow, Lysandus' Tomb, Woodborne Hall,
#   Castle Llugwych, Mantellan Crux — exits → overworld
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
DAGGER_ID  = find_map.call("Daggerfall City")
SHED_ID    = find_map.call("Shedungent")
SENT_ID    = find_map.call("Sentinel City")
UCRYPT_ID  = find_map.call("Underking's Crypt")
WAYREST_ID  = find_map.call("Wayrest City")
DIRENNI_ID  = find_map.call("Direnni Tower")
ORSINIUM_ID = find_map.call("Orsinium")
SCOURG_ID   = find_map.call("Scourg Barrow")
LTOMB_ID    = find_map.call("Lysandus' Tomb")
WBHALL_ID   = find_map.call("Woodborne Hall")
LLUGWYCH_ID = find_map.call("Castle Llugwych")
CRUX_ID     = find_map.call("Mantellan Crux")

# Overworld coordinates — canonical positions on WorldMap2 from
# docs/main_quest_locations.md and docs/worldmap_capitals.md (Daggerfall
# province at 320x160). The Iliac Bay separates the northern High Rock
# continent (Hold, Daggerfall, Wayrest, ...) from Sentinel and the Isle of
# Balfiera; those are reached by boat (see the main-quest boat beat).
HOLD_OW    = [34, 50]    # Privateer's Hold, Daggerfall coast
TOWN_OW    = [40, 52]    # Gothway Garden, coastal hamlet by the hold
ORCHARD_OW = [43, 52]    # Gothway Orchard, just east of town
DAGGER_OW  = [66, 68]    # Daggerfall city, south coast of High Rock
SHED_OW    = [309, 16]   # Shedungent, Wrothgarian Mountains (NE)
SENT_OW    = [127, 109]  # Sentinel, across the Bay in Hammerfell (island)
UCRYPT_OW  = [122, 110]  # Underking's Crypt, Sentinel's southern landmass
WAYREST_OW  = [274, 78]  # Wayrest, east High Rock coast
DIRENNI_OW  = [229, 65]  # Direnni Tower, Isle of Balfiera (island)
ORSINIUM_OW = [285, 46]  # Orsinium, Wrothgarian Mountains (E)
SCOURG_OW   = [306, 144] # Scourg Barrow, Dragontail Mountains (far SE)
LTOMB_OW    = [254, 67]  # Lysandus' Tomb, Menevia coast (E)
WBHALL_OW   = [274, 62]  # Woodborne Hall, near Wayrest
LLUGWYCH_OW = [108, 8]   # Castle Llugwych, Ykalon (N)
CRUX_OW     = [15, 30]   # Mantellan Crux marker (lore: reached by teleport)

# Arrival spots inside the locations
TOWN_ARRIVAL    = [5, 18]   # west gate, facing east
HOLD_ENTRANCE   = [17, 40]  # the starting cave position
DAGGER_ARRIVAL  = [30, 34]  # inside south gate, facing up
SHED_ARRIVAL    = [12, 11]  # inside entrance, facing up
SENT_ARRIVAL    = [20, 24]  # inside south gate, facing up
UCRYPT_ARRIVAL  = [10, 11]  # inside entrance, facing up
WAYREST_ARRIVAL  = [25, 34]  # inside south gate, facing up
DIRENNI_ARRIVAL  = [9, 12]   # inside entrance, facing up
ORSINIUM_ARRIVAL = [13, 15]  # inside entrance, facing up
SCOURG_ARRIVAL   = [12, 15]  # inside entrance, facing up
LTOMB_ARRIVAL    = [9, 11]   # inside entrance, facing up
WBHALL_ARRIVAL   = [9, 11]   # inside entrance, facing up
LLUGWYCH_ARRIVAL = [12, 15]  # inside entrance, facing up
CRUX_ARRIVAL     = [9, 12]   # inside entrance, facing up

ow = load_data(sprintf("Data/Map%03d.rvdata2", OW_ID))
backup_once(["Data/MapInfos.rvdata2",
             sprintf("Data/Map%03d.rvdata2", OW_ID),
             sprintf("Data/Map%03d.rvdata2", HOLD_ID),
             sprintf("Data/Map%03d.rvdata2", TOWN_ID),
             sprintf("Data/Map%03d.rvdata2", ORCHARD_ID),
             sprintf("Data/Map%03d.rvdata2", DAGGER_ID),
             sprintf("Data/Map%03d.rvdata2", SHED_ID),
             sprintf("Data/Map%03d.rvdata2", SENT_ID),
             sprintf("Data/Map%03d.rvdata2", UCRYPT_ID),
             sprintf("Data/Map%03d.rvdata2", WAYREST_ID),
             sprintf("Data/Map%03d.rvdata2", DIRENNI_ID),
             sprintf("Data/Map%03d.rvdata2", ORSINIUM_ID),
             sprintf("Data/Map%03d.rvdata2", SCOURG_ID),
             sprintf("Data/Map%03d.rvdata2", LTOMB_ID),
             sprintf("Data/Map%03d.rvdata2", WBHALL_ID),
             sprintf("Data/Map%03d.rvdata2", LLUGWYCH_ID),
             sprintf("Data/Map%03d.rvdata2", CRUX_ID)], "before-overworld-wiring")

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

# Add or replace Daggerfall City entrance event.
dag_ev = ow.events.values.find { |e| e.name == "OW: Daggerfall City" }
unless dag_ev
  eid = (ow.events.keys.max || 0) + 1
  dag_ev = RPG::Event.new(DAGGER_OW[0], DAGGER_OW[1])
  dag_ev.id = eid
  dag_ev.name = "OW: Daggerfall City"
  ow.events[eid] = dag_ev
end
dag_ev.x, dag_ev.y = DAGGER_OW[0], DAGGER_OW[1]
dag_ev.pages = []
pg = RPG::Event::Page.new
pg.trigger = 0  # action button
pg.graphic.character_name = "!Other1"
pg.graphic.character_index = 7
pg.graphic.direction = 2
pg.priority_type = 1
el = EventList.new
el.text("The walled city of Daggerfall, seat of", "King Gothryd and Queen Aubk-i.")
el.choices(["Enter", "Walk on"]) do |i|
  next unless i == 0
  el.se("Open1")
  el.transfer(DAGGER_ID, DAGGER_ARRIVAL[0], DAGGER_ARRIVAL[1], 8, 0)
end
pg.list = el.list
dag_ev.pages << pg

# Add or replace Shedungent entrance event.
shed_ev = ow.events.values.find { |e| e.name == "OW: Shedungent" }
unless shed_ev
  eid = (ow.events.keys.max || 0) + 1
  shed_ev = RPG::Event.new(SHED_OW[0], SHED_OW[1])
  shed_ev.id = eid
  shed_ev.name = "OW: Shedungent"
  ow.events[eid] = shed_ev
end
shed_ev.x, shed_ev.y = SHED_OW[0], SHED_OW[1]
shed_ev.pages = []
pg = RPG::Event::Page.new
pg.trigger = 0  # action button
pg.graphic.character_name = "!Door2"
pg.graphic.character_index = 0
pg.graphic.direction = 2
pg.priority_type = 1
el = EventList.new
el.text("A dark tower juts from the mountainside.", "This is Shedungent, castle of the witch Nulfaga.")
el.choices(["Enter", "Walk on"]) do |i|
  next unless i == 0
  el.se("Open1")
  el.transfer(SHED_ID, SHED_ARRIVAL[0], SHED_ARRIVAL[1], 8, 0)
end
pg.list = el.list
shed_ev.pages << pg

# Add or replace Sentinel City entrance event.
sent_ev = ow.events.values.find { |e| e.name == "OW: Sentinel City" }
unless sent_ev
  eid = (ow.events.keys.max || 0) + 1
  sent_ev = RPG::Event.new(SENT_OW[0], SENT_OW[1])
  sent_ev.id = eid
  sent_ev.name = "OW: Sentinel City"
  ow.events[eid] = sent_ev
end
sent_ev.x, sent_ev.y = SENT_OW[0], SENT_OW[1]
sent_ev.pages = []
pg = RPG::Event::Page.new
pg.trigger = 0
pg.graphic.character_name = "!Other1"
pg.graphic.character_index = 7
pg.graphic.direction = 2
pg.priority_type = 1
el = EventList.new
el.text("The desert city of Sentinel, jewel of", "Hammerfell. Queen Akorithi rules here.")
el.choices(["Enter", "Walk on"]) do |i|
  next unless i == 0
  el.se("Open1")
  el.transfer(SENT_ID, SENT_ARRIVAL[0], SENT_ARRIVAL[1], 8, 0)
end
pg.list = el.list
sent_ev.pages << pg

# Add or replace Underking's Crypt entrance event.
ucrypt_ev = ow.events.values.find { |e| e.name == "OW: Underking's Crypt" }
unless ucrypt_ev
  eid = (ow.events.keys.max || 0) + 1
  ucrypt_ev = RPG::Event.new(UCRYPT_OW[0], UCRYPT_OW[1])
  ucrypt_ev.id = eid
  ucrypt_ev.name = "OW: Underking's Crypt"
  ow.events[eid] = ucrypt_ev
end
ucrypt_ev.x, ucrypt_ev.y = UCRYPT_OW[0], UCRYPT_OW[1]
ucrypt_ev.pages = []
pg = RPG::Event::Page.new
pg.trigger = 0
pg.graphic.character_name = "!Door2"
pg.graphic.character_index = 0
pg.graphic.direction = 2
pg.priority_type = 1
el = EventList.new
el.text("A dark opening in the hillside. Old runes mark", "the entrance: once the Underking's domain.")
el.choices(["Go down", "Walk on"]) do |i|
  next unless i == 0
  el.se("Open1")
  el.transfer(UCRYPT_ID, UCRYPT_ARRIVAL[0], UCRYPT_ARRIVAL[1], 8, 0)
end
pg.list = el.list
ucrypt_ev.pages << pg

# Add or replace Wayrest City entrance event.
way_ev = ow.events.values.find { |e| e.name == "OW: Wayrest City" }
unless way_ev
  eid = (ow.events.keys.max || 0) + 1
  way_ev = RPG::Event.new(WAYREST_OW[0], WAYREST_OW[1])
  way_ev.id = eid
  way_ev.name = "OW: Wayrest City"
  ow.events[eid] = way_ev
end
way_ev.x, way_ev.y = WAYREST_OW[0], WAYREST_OW[1]
way_ev.pages = []
pg = RPG::Event::Page.new
pg.trigger = 0
pg.graphic.character_name = "!Other1"
pg.graphic.character_index = 7
pg.graphic.direction = 2
pg.priority_type = 1
el = EventList.new
el.text("The prosperous city of Wayrest, seat of", "King Eadwyre and Queen Barenziah.")
el.choices(["Enter", "Walk on"]) do |i|
  next unless i == 0
  el.se("Open1")
  el.transfer(WAYREST_ID, WAYREST_ARRIVAL[0], WAYREST_ARRIVAL[1], 8, 0)
end
pg.list = el.list
way_ev.pages << pg

# Add or replace Direnni Tower entrance event.
dir_ev = ow.events.values.find { |e| e.name == "OW: Direnni Tower" }
unless dir_ev
  eid = (ow.events.keys.max || 0) + 1
  dir_ev = RPG::Event.new(DIRENNI_OW[0], DIRENNI_OW[1])
  dir_ev.id = eid
  dir_ev.name = "OW: Direnni Tower"
  ow.events[eid] = dir_ev
end
dir_ev.x, dir_ev.y = DIRENNI_OW[0], DIRENNI_OW[1]
dir_ev.pages = []
pg = RPG::Event::Page.new
pg.trigger = 0
pg.graphic.character_name = "!Door2"
pg.graphic.character_index = 0
pg.graphic.direction = 2
pg.priority_type = 1
el = EventList.new
el.text("A crumbling tower on a rocky shore.", "This is Direnni Tower, home of Medora Direnni.")
el.choices(["Enter", "Walk on"]) do |i|
  next unless i == 0
  el.se("Open1")
  el.transfer(DIRENNI_ID, DIRENNI_ARRIVAL[0], DIRENNI_ARRIVAL[1], 8, 0)
end
pg.list = el.list
dir_ev.pages << pg

# Add or replace Orsinium entrance event.
ors_ev = ow.events.values.find { |e| e.name == "OW: Orsinium" }
unless ors_ev
  eid = (ow.events.keys.max || 0) + 1
  ors_ev = RPG::Event.new(ORSINIUM_OW[0], ORSINIUM_OW[1])
  ors_ev.id = eid
  ors_ev.name = "OW: Orsinium"
  ow.events[eid] = ors_ev
end
ors_ev.x, ors_ev.y = ORSINIUM_OW[0], ORSINIUM_OW[1]
ors_ev.pages = []
pg = RPG::Event::Page.new
pg.trigger = 0
pg.graphic.character_name = "!Door2"
pg.graphic.character_index = 0
pg.graphic.direction = 2
pg.priority_type = 1
el = EventList.new
el.text("The iron gates of Orsinium, stronghold of", "Gortwog, Warlord of the Orcs.")
el.choices(["Enter", "Walk on"]) do |i|
  next unless i == 0
  el.se("Open1")
  el.transfer(ORSINIUM_ID, ORSINIUM_ARRIVAL[0], ORSINIUM_ARRIVAL[1], 8, 0)
end
pg.list = el.list
ors_ev.pages << pg

# Add or replace Scourg Barrow entrance event.
scourg_ev = ow.events.values.find { |e| e.name == "OW: Scourg Barrow" }
unless scourg_ev
  eid = (ow.events.keys.max || 0) + 1
  scourg_ev = RPG::Event.new(SCOURG_OW[0], SCOURG_OW[1])
  scourg_ev.id = eid
  scourg_ev.name = "OW: Scourg Barrow"
  ow.events[eid] = scourg_ev
end
scourg_ev.x, scourg_ev.y = SCOURG_OW[0], SCOURG_OW[1]
scourg_ev.pages = []
pg = RPG::Event::Page.new
pg.trigger = 0
pg.graphic.character_name = "!Door2"
pg.graphic.character_index = 0
pg.graphic.direction = 2
pg.priority_type = 1
el = EventList.new
el.text("A dark barrow entrance in the mountains.", "This is Scourg Barrow, crypt of the Necromancers.")
el.choices(["Enter", "Walk on"]) do |i|
  next unless i == 0
  el.se("Open1")
  el.transfer(SCOURG_ID, SCOURG_ARRIVAL[0], SCOURG_ARRIVAL[1], 8, 0)
end
pg.list = el.list
scourg_ev.pages << pg

# Add or replace Lysandus' Tomb entrance event.
ltomb_ev = ow.events.values.find { |e| e.name == "OW: Lysandus' Tomb" }
unless ltomb_ev
  eid = (ow.events.keys.max || 0) + 1
  ltomb_ev = RPG::Event.new(LTOMB_OW[0], LTOMB_OW[1])
  ltomb_ev.id = eid
  ltomb_ev.name = "OW: Lysandus' Tomb"
  ow.events[eid] = ltomb_ev
end
ltomb_ev.x, ltomb_ev.y = LTOMB_OW[0], LTOMB_OW[1]
ltomb_ev.pages = []
pg = RPG::Event::Page.new
pg.trigger = 0
pg.graphic.character_name = "!Door2"
pg.graphic.character_index = 0
pg.graphic.direction = 2
pg.priority_type = 1
el = EventList.new
el.text("A hidden crypt beneath the battlefield of", "Cryngaine. The true tomb of King Lysandus.")
el.choices(["Enter", "Walk on"]) do |i|
  next unless i == 0
  el.se("Open1")
  el.transfer(LTOMB_ID, LTOMB_ARRIVAL[0], LTOMB_ARRIVAL[1], 8, 0)
end
pg.list = el.list
ltomb_ev.pages << pg

# Add or replace Woodborne Hall entrance event.
wbhall_ev = ow.events.values.find { |e| e.name == "OW: Woodborne Hall" }
unless wbhall_ev
  eid = (ow.events.keys.max || 0) + 1
  wbhall_ev = RPG::Event.new(WBHALL_OW[0], WBHALL_OW[1])
  wbhall_ev.id = eid
  wbhall_ev.name = "OW: Woodborne Hall"
  ow.events[eid] = wbhall_ev
end
wbhall_ev.x, wbhall_ev.y = WBHALL_OW[0], WBHALL_OW[1]
wbhall_ev.pages = []
pg = RPG::Event::Page.new
pg.trigger = 0
pg.graphic.character_name = "!Door2"
pg.graphic.character_index = 0
pg.graphic.direction = 2
pg.priority_type = 1
el = EventList.new
el.text("The private estate of Lord Woodborne,", "a noble of Wayrest.")
el.choices(["Enter", "Walk on"]) do |i|
  next unless i == 0
  el.se("Open1")
  el.transfer(WBHALL_ID, WBHALL_ARRIVAL[0], WBHALL_ARRIVAL[1], 8, 0)
end
pg.list = el.list
wbhall_ev.pages << pg

# Add or replace Castle Llugwych entrance event.
llugwych_ev = ow.events.values.find { |e| e.name == "OW: Castle Llugwych" }
unless llugwych_ev
  eid = (ow.events.keys.max || 0) + 1
  llugwych_ev = RPG::Event.new(LLUGWYCH_OW[0], LLUGWYCH_OW[1])
  llugwych_ev.id = eid
  llugwych_ev.name = "OW: Castle Llugwych"
  ow.events[eid] = llugwych_ev
end
llugwych_ev.x, llugwych_ev.y = LLUGWYCH_OW[0], LLUGWYCH_OW[1]
llugwych_ev.pages = []
pg = RPG::Event::Page.new
pg.trigger = 0
pg.graphic.character_name = "!Door2"
pg.graphic.character_index = 0
pg.graphic.direction = 2
pg.priority_type = 1
el = EventList.new
el.text("A crumbling castle ruin along the coast.", "This is Castle Llugwych.")
el.choices(["Enter", "Walk on"]) do |i|
  next unless i == 0
  el.se("Open1")
  el.transfer(LLUGWYCH_ID, LLUGWYCH_ARRIVAL[0], LLUGWYCH_ARRIVAL[1], 8, 0)
end
pg.list = el.list
llugwych_ev.pages << pg

# Add or replace Mantellan Crux entrance event.
crux_ev = ow.events.values.find { |e| e.name == "OW: Mantellan Crux" }
unless crux_ev
  eid = (ow.events.keys.max || 0) + 1
  crux_ev = RPG::Event.new(CRUX_OW[0], CRUX_OW[1])
  crux_ev.id = eid
  crux_ev.name = "OW: Mantellan Crux"
  ow.events[eid] = crux_ev
end
crux_ev.x, crux_ev.y = CRUX_OW[0], CRUX_OW[1]
crux_ev.pages = []
pg = RPG::Event::Page.new
pg.trigger = 0
pg.graphic.character_name = "!Door2"
pg.graphic.character_index = 0
pg.graphic.direction = 2
pg.priority_type = 1
el = EventList.new
el.text("A shimmering portal to Aetherius.", "The Mantellan Crux lies beyond.")
el.choices(["Enter", "Walk on"]) do |i|
  next unless i == 0
  el.se("Open1")
  el.transfer(CRUX_ID, CRUX_ARRIVAL[0], CRUX_ARRIVAL[1], 8, 0)
end
pg.list = el.list
crux_ev.pages << pg

save_data(ow, sprintf("Data/Map%03d.rvdata2", OW_ID))
L.log("overworld: ...llugwych #{llugwych_ev.id}, crux #{crux_ev.id}")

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

# The road is two tiles wide, so there is one event per lane.
west_evs = town.events.values.select { |e| e.name.start_with?("GG: Road west") }
raise "no west road events in town" if west_evs.empty?
west_evs.each do |ev|
  ev.pages = [RPG::Event::Page.new]
  pg = ev.pages[0]
  pg.trigger = 1  # player touch
  pg.priority_type = 0  # below
  el = EventList.new
  el.text("The road leads out into the coastal hills.")
  el.choices(["Leave town", "Stay"]) do |i|
    if i == 0
      el.se("Open1")
      el.transfer(OW_ID, TOWN_OW[0] - 1, TOWN_OW[1], 4, 0)
    else
      el.route(-1, [[3]], true, true)  # step back east
    end
  end
  pg.list = el.list
end
L.log("town: #{west_evs.size} west road events → overworld (#{TOWN_OW[0] - 1},#{TOWN_OW[1]})")

save_data(town, sprintf("Data/Map%03d.rvdata2", TOWN_ID))

#--- Gothway Orchard: east road → overworld -----------------------------------
orchard = load_data(sprintf("Data/Map%03d.rvdata2", ORCHARD_ID))

east_evs = orchard.events.values.select { |e| e.name =~ /road east/i }
raise "no east road events in orchard" if east_evs.empty?
east_evs.each do |ev|
  ev.pages = [RPG::Event::Page.new]
  pg = ev.pages[0]
  pg.trigger = 1  # player touch
  pg.priority_type = 0
  el = EventList.new
  el.text("The road climbs east into the hills beyond the", "orchard.")
  el.choices(["Continue east", "Turn back"]) do |i|
    if i == 0
      el.transfer(OW_ID, ORCHARD_OW[0], ORCHARD_OW[1], 6, 0)
    else
      el.route(-1, [[2]], true, true)  # step back west
    end
  end
  pg.list = el.list
end
L.log("orchard: #{east_evs.size} east road events → overworld (#{ORCHARD_OW[0]},#{ORCHARD_OW[1]})")

save_data(orchard, sprintf("Data/Map%03d.rvdata2", ORCHARD_ID))

#--- Shedungent: exit stairs → overworld ----------------------------------------
shed = load_data(sprintf("Data/Map%03d.rvdata2", SHED_ID))
shed_exit = shed.events.values.find { |e| e.name == "SH: Exit stairs" }
if shed_exit
  shed_exit.pages = [RPG::Event::Page.new]
  pg = shed_exit.pages[0]
  pg.trigger = 1  # player touch
  pg.priority_type = 0
  el = EventList.new
  el.text("You climb the stairs and emerge into the", "cold mountain air.")
  el.choices(["Leave Shedungent", "Stay"]) do |i|
    next unless i == 0
    el.se("Move", 60)
    el.transfer(OW_ID, SHED_OW[0], SHED_OW[1] + 1, 2, 0)
  end
  pg.list = el.list
  save_data(shed, sprintf("Data/Map%03d.rvdata2", SHED_ID))
  L.log("shedungent: exit stairs → overworld (#{SHED_OW[0]},#{SHED_OW[1] + 1})")
else
  L.log("WARNING: no exit stairs found in Shedungent")
end

#--- Sentinel City: south gate → overworld --------------------------------------
sent = load_data(sprintf("Data/Map%03d.rvdata2", SENT_ID))
sent.events.values.select { |e| e.name == "SN: South gate" }.each do |ev|
  ev.pages = [RPG::Event::Page.new]
  pg = ev.pages[0]
  pg.trigger = 1
  pg.priority_type = 0
  el = EventList.new
  el.text("The road leads south from the city gates.")
  el.choices(["Leave the city", "Stay"]) do |i|
    next unless i == 0
    el.se("Move", 60)
    el.transfer(OW_ID, SENT_OW[0], SENT_OW[1] + 1, 2, 0)
  end
  pg.list = el.list
end
save_data(sent, sprintf("Data/Map%03d.rvdata2", SENT_ID))
L.log("sentinel: south gate → overworld (#{SENT_OW[0]},#{SENT_OW[1] + 1})")

#--- Underking's Crypt: exit stairs → overworld ---------------------------------
ucrypt = load_data(sprintf("Data/Map%03d.rvdata2", UCRYPT_ID))
ucrypt_exit = ucrypt.events.values.find { |e| e.name == "UC: Exit stairs" }
if ucrypt_exit
  ucrypt_exit.pages = [RPG::Event::Page.new]
  pg = ucrypt_exit.pages[0]
  pg.trigger = 1
  pg.priority_type = 0
  el = EventList.new
  el.text("You climb the crumbling stairs and emerge", "into daylight.")
  el.choices(["Leave the crypt", "Stay"]) do |i|
    next unless i == 0
    el.se("Move", 60)
    el.transfer(OW_ID, UCRYPT_OW[0], UCRYPT_OW[1] + 1, 2, 0)
  end
  pg.list = el.list
  save_data(ucrypt, sprintf("Data/Map%03d.rvdata2", UCRYPT_ID))
  L.log("underking crypt: exit stairs → overworld (#{UCRYPT_OW[0]},#{UCRYPT_OW[1] + 1})")
else
  L.log("WARNING: no exit stairs found in Underking's Crypt")
end

#--- Wayrest City: south gate → overworld ----------------------------------------
wayrest = load_data(sprintf("Data/Map%03d.rvdata2", WAYREST_ID))
wayrest.events.values.select { |e| e.name == "WR: South gate" }.each do |ev|
  ev.pages = [RPG::Event::Page.new]
  pg = ev.pages[0]
  pg.trigger = 1
  pg.priority_type = 0
  el = EventList.new
  el.text("The road leads south from the city gates.")
  el.choices(["Leave the city", "Stay"]) do |i|
    next unless i == 0
    el.se("Move", 60)
    el.transfer(OW_ID, WAYREST_OW[0], WAYREST_OW[1] + 1, 2, 0)
  end
  pg.list = el.list
end
save_data(wayrest, sprintf("Data/Map%03d.rvdata2", WAYREST_ID))
L.log("wayrest: south gate → overworld (#{WAYREST_OW[0]},#{WAYREST_OW[1] + 1})")

#--- Direnni Tower: exit stairs → overworld --------------------------------------
direnni = load_data(sprintf("Data/Map%03d.rvdata2", DIRENNI_ID))
direnni_exit = direnni.events.values.find { |e| e.name == "DT: Exit stairs" }
if direnni_exit
  direnni_exit.pages = [RPG::Event::Page.new]
  pg = direnni_exit.pages[0]
  pg.trigger = 1
  pg.priority_type = 0
  el = EventList.new
  el.text("You descend the crumbling tower stairs and", "emerge onto the rocky shore.")
  el.choices(["Leave the tower", "Stay"]) do |i|
    next unless i == 0
    el.se("Move", 60)
    el.transfer(OW_ID, DIRENNI_OW[0], DIRENNI_OW[1] + 1, 2, 0)
  end
  pg.list = el.list
  save_data(direnni, sprintf("Data/Map%03d.rvdata2", DIRENNI_ID))
  L.log("direnni: exit stairs → overworld (#{DIRENNI_OW[0]},#{DIRENNI_OW[1] + 1})")
else
  L.log("WARNING: no exit stairs found in Direnni Tower")
end

#--- Orsinium: exit stairs → overworld -------------------------------------------
orsinium = load_data(sprintf("Data/Map%03d.rvdata2", ORSINIUM_ID))
orsinium_exit = orsinium.events.values.find { |e| e.name == "OR: Exit stairs" }
if orsinium_exit
  orsinium_exit.pages = [RPG::Event::Page.new]
  pg = orsinium_exit.pages[0]
  pg.trigger = 1
  pg.priority_type = 0
  el = EventList.new
  el.text("You climb the iron stairs and emerge from", "the orc stronghold.")
  el.choices(["Leave Orsinium", "Stay"]) do |i|
    next unless i == 0
    el.se("Move", 60)
    el.transfer(OW_ID, ORSINIUM_OW[0], ORSINIUM_OW[1] + 1, 2, 0)
  end
  pg.list = el.list
  save_data(orsinium, sprintf("Data/Map%03d.rvdata2", ORSINIUM_ID))
  L.log("orsinium: exit stairs → overworld (#{ORSINIUM_OW[0]},#{ORSINIUM_OW[1] + 1})")
else
  L.log("WARNING: no exit stairs found in Orsinium")
end

#--- Scourg Barrow: exit stairs → overworld ------------------------------------
scourg = load_data(sprintf("Data/Map%03d.rvdata2", SCOURG_ID))
scourg_exit = scourg.events.values.find { |e| e.name == "SB: Exit stairs" }
if scourg_exit
  scourg_exit.pages = [RPG::Event::Page.new]
  pg = scourg_exit.pages[0]
  pg.trigger = 1
  pg.priority_type = 0
  el = EventList.new
  el.text("You climb the crumbling stairs and emerge", "into the mountain air.")
  el.choices(["Leave Scourg Barrow", "Stay"]) do |i|
    next unless i == 0
    el.se("Move", 60)
    el.transfer(OW_ID, SCOURG_OW[0], SCOURG_OW[1] + 1, 2, 0)
  end
  pg.list = el.list
  save_data(scourg, sprintf("Data/Map%03d.rvdata2", SCOURG_ID))
  L.log("scourg barrow: exit stairs → overworld (#{SCOURG_OW[0]},#{SCOURG_OW[1] + 1})")
else
  L.log("WARNING: no exit stairs found in Scourg Barrow")
end

#--- Lysandus' Tomb: exit stairs → overworld -----------------------------------
ltomb = load_data(sprintf("Data/Map%03d.rvdata2", LTOMB_ID))
ltomb_exit = ltomb.events.values.find { |e| e.name == "LT: Exit stairs" }
if ltomb_exit
  ltomb_exit.pages = [RPG::Event::Page.new]
  pg = ltomb_exit.pages[0]
  pg.trigger = 1
  pg.priority_type = 0
  el = EventList.new
  el.text("You climb the stairs and emerge from the", "hidden crypt.")
  el.choices(["Leave the Tomb", "Stay"]) do |i|
    next unless i == 0
    el.se("Move", 60)
    el.transfer(OW_ID, LTOMB_OW[0], LTOMB_OW[1] + 1, 2, 0)
  end
  pg.list = el.list
  save_data(ltomb, sprintf("Data/Map%03d.rvdata2", LTOMB_ID))
  L.log("lysandus tomb: exit stairs → overworld (#{LTOMB_OW[0]},#{LTOMB_OW[1] + 1})")
else
  L.log("WARNING: no exit stairs found in Lysandus' Tomb")
end

#--- Woodborne Hall: exit stairs → overworld -----------------------------------
wbhall = load_data(sprintf("Data/Map%03d.rvdata2", WBHALL_ID))
wbhall_exit = wbhall.events.values.find { |e| e.name == "WH: Exit stairs" }
if wbhall_exit
  wbhall_exit.pages = [RPG::Event::Page.new]
  pg = wbhall_exit.pages[0]
  pg.trigger = 1
  pg.priority_type = 0
  el = EventList.new
  el.text("You leave the hall and step out into the", "cool air.")
  el.choices(["Leave Woodborne Hall", "Stay"]) do |i|
    next unless i == 0
    el.se("Move", 60)
    el.transfer(OW_ID, WBHALL_OW[0], WBHALL_OW[1] + 1, 2, 0)
  end
  pg.list = el.list
  save_data(wbhall, sprintf("Data/Map%03d.rvdata2", WBHALL_ID))
  L.log("woodborne hall: exit stairs → overworld (#{WBHALL_OW[0]},#{WBHALL_OW[1] + 1})")
else
  L.log("WARNING: no exit stairs found in Woodborne Hall")
end

#--- Castle Llugwych: exit stairs → overworld ----------------------------------
llugwych = load_data(sprintf("Data/Map%03d.rvdata2", LLUGWYCH_ID))
llugwych_exit = llugwych.events.values.find { |e| e.name == "CL: Exit stairs" }
if llugwych_exit
  llugwych_exit.pages = [RPG::Event::Page.new]
  pg = llugwych_exit.pages[0]
  pg.trigger = 1
  pg.priority_type = 0
  el = EventList.new
  el.text("You pick your way through the crumbling", "castle and emerge outside.")
  el.choices(["Leave Castle Llugwych", "Stay"]) do |i|
    next unless i == 0
    el.se("Move", 60)
    el.transfer(OW_ID, LLUGWYCH_OW[0], LLUGWYCH_OW[1] + 1, 2, 0)
  end
  pg.list = el.list
  save_data(llugwych, sprintf("Data/Map%03d.rvdata2", LLUGWYCH_ID))
  L.log("castle llugwych: exit stairs → overworld (#{LLUGWYCH_OW[0]},#{LLUGWYCH_OW[1] + 1})")
else
  L.log("WARNING: no exit stairs found in Castle Llugwych")
end

#--- Mantellan Crux: exit stairs → overworld -----------------------------------
crux = load_data(sprintf("Data/Map%03d.rvdata2", CRUX_ID))
crux_exit = crux.events.values.find { |e| e.name == "MC: Exit stairs" }
if crux_exit
  crux_exit.pages = [RPG::Event::Page.new]
  pg = crux_exit.pages[0]
  pg.trigger = 1
  pg.priority_type = 0
  el = EventList.new
  el.text("You feel reality shift around you as you", "step back from the Crux.")
  el.choices(["Leave the Crux", "Stay"]) do |i|
    next unless i == 0
    el.se("Move", 60)
    el.transfer(OW_ID, CRUX_OW[0], CRUX_OW[1] + 1, 2, 0)
  end
  pg.list = el.list
  save_data(crux, sprintf("Data/Map%03d.rvdata2", CRUX_ID))
  L.log("mantellan crux: exit stairs → overworld (#{CRUX_OW[0]},#{CRUX_OW[1] + 1})")
else
  L.log("WARNING: no exit stairs found in Mantellan Crux")
end
