# Adds quest-spot events to existing dungeons for the procedural quest
# generator (src/systems/quest_gen.rb).  Run AFTER make_privateers_hold.rb
# and make_barrowmere.rb (needs their maps and troops).  Rerunnable: removes
# old QS: events and recreates them.  Editor must be closed.
#   bash tools/datatool.sh tools/data/make_quest_spots.rb

eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")
L = DF::DataTool

infos  = load_data("Data/MapInfos.rvdata2")
troops = load_data("Data/Troops.rvdata2")

find_map = lambda { |name| infos.keys.find { |k| infos[k].name == name } or raise "no map #{name}" }
find_troop = lambda { |name|
  (1...troops.size).find { |k| troops[k] && troops[k].name == name } or raise "no troop #{name}"
}

HOLD_ID    = find_map.call("Privateer's Hold")
CRYPT_ID   = find_map.call("Barrowmere Crypt")
TEMPLE_NAME = "Gothway Temple of Arkay"

# Lose condition: wake in the Temple of Arkay (same as contract enemies).
temple_id = find_map.call(TEMPLE_NAME)
temple = load_data(sprintf("Data/Map%03d.rvdata2", temple_id))
texit = temple.events.values.find { |e| e.name == "GG: Exit" } or raise "temple has no exit"
TX, TY = texit.x, texit.y

lose_hold = lambda do |el|
  el.recover_all
  el.text("You black out.")
  el.text("You wake in the Temple of Arkay, battered but", "alive. Someone found you on the road.")
  el.transfer(temple_id, TX, TY - 2, 8, 0)
end

lose_crypt = lambda do |el|
  el.recover_all
  el.text("Bone and darkness, then nothing.")
  el.text("You wake in the Temple of Arkay, bandaged and", "bruised. Someone dragged you to the road.")
  el.transfer(temple_id, TX, TY - 2, 8, 0)
end

# Quest spot enemy: like contract_enemy but calls QuestGen.spot_kill.
def quest_spot(map, name, x, y, opts)
  old = map.events.values.find { |e| e.name == name }
  map.events.delete(old.id) if old
  eid = (map.events.keys.max || 0) + 1
  e = make_event(eid, name, x, y, :priority => 0)
  add_page(e, :switch => opts[:switch], :char => opts[:char], :index => opts[:index] || 0,
           :trigger => 2, :move => opts[:wander] ? 1 : 0) do |el|
    el.battle(opts[:troop],
      lambda {
        el.script("DF::QuestGen.spot_kill(#{opts[:spot_key].inspect})")
        el.self_switch("A")
      },
      lambda { opts[:lose].call(el) },
      lambda { el.route(-1, [[13]], true, true) })
  end
  add_page(e, :self_switch => "A", :priority => 0)
  map.events[eid] = e
  L.log("  #{name}: event #{eid} at (#{x},#{y}), switch #{opts[:switch]}, troop #{opts[:troop]}")
  e
end

#--- Privateer's Hold quest spots ---------------------------------------------
hold = load_data(sprintf("Data/Map%03d.rvdata2", HOLD_ID))
backup_once([sprintf("Data/Map%03d.rvdata2", HOLD_ID),
             sprintf("Data/Map%03d.rvdata2", CRYPT_ID)], "before-quest-spots")

L.log("--- Privateer's Hold ---")
quest_spot(hold, "QS: Hold vermin", 28, 18,
  :switch => 404, :spot_key => "ph_qspot_1",
  :troop => find_troop.call("PH: Rat"),
  :char => "Monster3", :index => 4, :wander => true,
  :lose => lose_hold)

quest_spot(hold, "QS: Hold bat", 14, 38,
  :switch => 405, :spot_key => "ph_qspot_2",
  :troop => find_troop.call("PH: Giant Bat"),
  :char => "Monster3", :index => 0, :wander => true,
  :lose => lose_hold)

save_data(hold, sprintf("Data/Map%03d.rvdata2", HOLD_ID))

#--- Barrowmere Crypt quest spots ---------------------------------------------
crypt = load_data(sprintf("Data/Map%03d.rvdata2", CRYPT_ID))

L.log("--- Barrowmere Crypt ---")
quest_spot(crypt, "QS: Crypt skeleton", 12, 8,
  :switch => 406, :spot_key => "bm_qspot_1",
  :troop => find_troop.call("BM: Skeletal Warrior"),
  :char => "Monster4", :index => 2, :wander => true,
  :lose => lose_crypt)

quest_spot(crypt, "QS: Crypt undead", 8, 5,
  :switch => 407, :spot_key => "bm_qspot_2",
  :troop => find_troop.call("BM: Zombie"),
  :char => "Monster4", :index => 0,
  :lose => lose_crypt)

save_data(crypt, sprintf("Data/Map%03d.rvdata2", CRYPT_ID))

L.log("quest spots placed: 2 in hold, 2 in crypt")
