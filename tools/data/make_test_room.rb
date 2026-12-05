# Builds the Phase 2 test room: a Fighters Guild hall (map "DEV: Test Room")
# where you can pick a class, join the guild, take a contract with a 3-day deadline, fight
# the rat nest, collect the fee, spar, drill a skill, wait for the 28-day rank
# check, and get promoted. Adds a crystal next to INN_SPOT in Gothway Inn that
# warps there. Rerunnable: rebuilds the room and the crystal in place. Backs up
# MapInfos and the inn map. Editor must be closed.
#   bash tools/datatool.sh tools/data/make_test_room.rb

eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")
L = DF::DataTool
INN_NAME    = "Gothway Inn"
INN_SPOT    = [5, 10]              # the room's door leads here; the crystal goes next to it
ROOM_NAME   = "DEV: Test Room"
PORTAL_NAME = "DEV: Test Room crystal"
W, H = 20, 13                      # one 640x416 screen
ROOM_START = [10, 3]

# Interior tileset (Inside_A4/A5/B), same wood style as Gothway Inn.
FLOOR     = 1552                   # A5 yellow tile floor
# Autotile kinds count from A1 (A4 starts at kind 80): Inside_A4 column 0 of
# its second block, the inn's wood wall (tile ids 6656.. and 7040..).
WALL_TOP  = 96                     # wood wall top
WALL_FACE = 104                    # wood wall face
B = { :bed => [[80, 81], [88, 89]], :clock => [160, 168], :notice => 162,
      :shield => 192, :swords => 193, :pot => 200, :hole => [229, 237] }

#--- load, back up -----------------------------------------------------------
infos = load_data("Data/MapInfos.rvdata2")
inn_id = infos.keys.find { |k| infos[k].name == INN_NAME } or raise "no map named #{INN_NAME}"
inn_file = sprintf("Data/Map%03d.rvdata2", inn_id)
backup_once(["Data/MapInfos.rvdata2", inn_file], "before-test-room")

room_id = infos.keys.find { |k| infos[k].name == ROOM_NAME } || (infos.keys.max + 1)
unless infos[room_id]
  info = RPG::MapInfo.new
  info.name = ROOM_NAME
  info.parent_id = 0
  info.order = infos.values.map { |i| i.order }.max + 1
  infos[room_id] = info
end

#--- tiles -------------------------------------------------------------------
map = RPG::Map.new(W, H)
map.tileset_id = 3
map.display_name = "Fighters Guild (test)"
map.note = "Phase 2 test room. Built by tools/data/make_test_room.rb; rerun it instead of editing by hand."
kind_at = lambda do |x, y|
  return :top if x < 0 || y < 0 || x >= W || y >= H       # off-map joins walls
  return :top if x == 0 || x == W - 1 || y == 0 || y == H - 1
  return :face if y <= 2
  :floor
end
H.times do |y|
  W.times do |x|
    k = kind_at.call(x, y)
    same = lambda { |dx, dy| kind_at.call(x + dx, y + dy) == k }
    map.data[x, y, 0] = case k
                        when :top  then autotile_id(WALL_TOP, floor_shape(same))
                        when :face then autotile_id(WALL_FACE, wall_shape(same))
                        else FLOOR
                        end
  end
end
put = lambda { |x, y, id| map.data[x, y, 2] = id }
put.call(17, 4, B[:bed][0][0]); put.call(18, 4, B[:bed][0][1])
put.call(17, 5, B[:bed][1][0]); put.call(18, 5, B[:bed][1][1])
put.call(13, 2, B[:clock][0]); put.call(13, 3, B[:clock][1])
put.call(5, 2, B[:notice])
put.call(2, 1, B[:shield]); put.call(3, 1, B[:swords])
put.call(1, 11, B[:pot]); put.call(18, 11, B[:pot])
put.call(16, 9, B[:hole][0]); put.call(16, 10, B[:hole][1])

#--- events ------------------------------------------------------------------
Q = '"test_rats"'
events = []
events << make_event(1, "Door: back to the inn", 10, 2, :char => "!Door1", :index => 4, :pattern => 0, :fix => true) do |e|
  e.transfer(inn_id, INN_SPOT[0], INN_SPOT[1], 2)
end
events << make_event(2, "Guildmaster (df_guildmaster)", 4, 5, :char => "People1", :index => 0) do |e|
  e.text("The Guildmaster looks you over.")
  e.script("df_guildmaster(41)")
end
events << make_event(3, "Contract clerk (quest)", 7, 5, :char => "People2", :index => 1) do |e|
  e.if_script("DF.member?(41)", lambda {
    e.text("Contracts are for guild members.", "Talk to the Guildmaster first.")
  }) do
    e.if_script("DF.quest_active?(#{Q}) && DF.quest_stage(#{Q}) >= 1", lambda {
      e.if_script("DF.quest_active?(#{Q})", lambda {
        e.text("Rats have nested under the floor by the east wall.",
               "Clear them out within 3 days. The guild pays 50 gold.")
        e.choices(["Accept", "Decline"]) do |i|
          next unless i == 0
          e.script("DF.quest_start(#{Q}, \"Rats in the Cellar\",\n" \
                   "  :giver => \"Contract Clerk\", :faction => 41, :days => 3,\n" \
                   "  :text => \"Clear the rat nest by the east wall of the guild hall.\",\n" \
                   "  :done_rep => 10, :fail_rep => -5, :restart => true)")
          e.text("Good. Don't let them bite.")
        end
      }) do
        e.script("df_say(sprintf(\"The rats are still there. %d days left.\", DF.quest_days_left(#{Q})))")
      end
    }) do
      e.text("The nest is cleared? Good work. Here's your fee.")
      e.script("DF.quest_done(#{Q}, \"Collected 50 gold from the clerk.\")")
      e.gold(50)
    end
  end
end
events << make_event(4, "Clock (date/time codes)", 13, 3) do |e|
  e.text("The clock reads \\TIME.", "Today is \\DATE.")
end
events << make_event(5, "Bed (rest / wait)", 17, 5) do |e|
  e.text("Rest how long?")
  e.choices(["Until dawn", "One day", "28 days (rank check)", "Cancel"]) do |i|
    case i
    when 0 then e.script("DF.rest_until(6)")
    when 1 then e.script("DF.cal.advance(24 * 60)"); e.recover_all
    when 2 then e.script("DF.cal.advance(28 * 24 * 60)"); e.recover_all
    end
    e.text("It is \\DATE, \\TIME.") if i < 3
  end
end
events << make_event(6, "Rat nest (quest battle)", 16, 10) do |e|
  e.if_script("DF.quest_active?(#{Q}) && DF.quest_stage(#{Q}) == 0", lambda {
    e.text("A dark hole in the floor. Something squeaks.")
  }) do
    e.text("Rats boil out of the hole!")
    e.battle(11, lambda {
      e.script("DF.quest_set_stage(#{Q}, 1)\n" \
               "DF.quest_note(#{Q}, \"Killed the rats in the nest. Back to the clerk.\")")
      e.text("The nest is clear.")
    }, lambda {
      e.recover_all
      e.text("You crawl away, bitten and bleeding.")
    })
  end
end
events << make_event(7, "Training post (fight / drill)", 3, 9, :char => "!Other1", :index => 0, :pattern => 0, :fix => true) do |e|
  e.text("A training post. Spar with the guild's rats, or drill?")
  e.choices(["Spar (random tier 1 fight)", "Drill Long Blade (2 hours)", "Leave"]) do |i|
    case i
    when 0
      e.script("$game_variables[401] = 11 + rand(3)")
      e.battle([:var, 401], lambda { }, lambda { e.recover_all })
    when 1
      e.script("DF.tally(\"Long Blade\", nil, 10)\nDF.cal.advance(120)")
      e.text("You drill until your arms ache. It is \\TIME.")
    end
  end
end
events << make_event(8, "Notice (status)", 5, 2) do |e|
  e.script("a = $game_party.leader\n" \
           "sk = DF::Factions.skills(41).map { |i| \"#{'#{DF::SkillConfig::NAMES[i]}'} #{'#{a.df_skills[i]}'}\" }\n" \
           "df_say(sprintf(\"%s, level %d. %s, %s.\", a.name, a.level, DF.cal.date_string, DF.cal.time_string))\n" \
           "df_say(sprintf(\"Fighters Guild: rep %d, %s.\", DF.rep(41),\n" \
           "  DF.member?(41) ? DF::Factions.title(41) : \"not a member\"))\n" \
           "df_say(\"Guild skills:\\n\" + sk[0, 4].join(\", \") + \"\\n\" + sk[4..-1].join(\", \"))")
end
events << make_event(9, "Class registrar (df_choose_class)", 11, 6, :char => "People4", :index => 2) do |e|
  e.text("Want to change your class? Your skills will be rolled again.")
  e.script("df_choose_class(nil, true)")
  e.script("df_say(sprintf(\"You are a %s.\", $game_party.leader.class.name))")
end
map.events = {}
events.each { |e| map.events[e.id] = e }
save_data(map, sprintf("Data/Map%03d.rvdata2", room_id))
save_data(infos, "Data/MapInfos.rvdata2")
L.log("room: map #{room_id} #{ROOM_NAME} #{W}x#{H}, #{events.size} events")

#--- crystal in the inn ------------------------------------------------
smap = load_data(inn_file)
sts = load_data("Data/Tilesets.rvdata2")[smap.tileset_id]
old = smap.events.values.find { |e| e.name == PORTAL_NAME }
smap.events.delete(old.id) if old
taken = smap.events.values.map { |e| [e.x, e.y] }
walkable = lambda do |x, y|
  next false if x < 0 || y < 0 || x >= smap.width || y >= smap.height
  next false if taken.include?([x, y]) || [x, y] == INN_SPOT
  ids = [0, 1, 2].map { |z| smap.data[x, y, z] }
  next false if ids[0] == 0
  ids.all? { |t| t == 0 || sts.flags[t] & 0x10 != 0 || sts.flags[t] & 0x0f == 0 }
end
# Open floor only (all four sides walkable), so it never plugs a doorway.
open_floor = lambda do |x, y|
  walkable.call(x, y) && [[1, 0], [-1, 0], [0, 1], [0, -1]].all? do |dx, dy|
    nx, ny = x + dx, y + dy
    [nx, ny] == INN_SPOT || walkable.call(nx, ny)
  end
end
spot = nil
(1..6).each do |r|
  cands = []
  (-r..r).each { |dx| (-r..r).each { |dy| cands << [INN_SPOT[0] + dx, INN_SPOT[1] + dy] if [dx.abs, dy.abs].max == r } }
  cands.reject! { |x, y| x == INN_SPOT[0] && y < INN_SPOT[1] }   # not in the way in from the door
  spot = cands.sort_by { |x, y| (x - INN_SPOT[0]).abs + (y - INN_SPOT[1]).abs }.find { |x, y| open_floor.call(x, y) }
  break if spot
end
raise "no free floor next to INN_SPOT" unless spot
pid = (smap.events.keys.max || 0) + 1
smap.events[pid] = make_event(pid, PORTAL_NAME, spot[0], spot[1], :char => "!Crystal", :index => 0, :step => true) do |e|
  e.text("(Dev) Warp to the Phase 2 test room?")
  e.choices(["Warp", "Stay"]) { |i| e.transfer(room_id, ROOM_START[0], ROOM_START[1], 2) if i == 0 }
end
save_data(smap, inn_file)
L.log("crystal: event #{pid} at (#{spot[0]},#{spot[1]}) on map #{inn_id} #{INN_NAME}")
L.log("backups in backups/*.before-test-room.rvdata2")
