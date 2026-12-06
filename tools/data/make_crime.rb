# Builds the crime system's shared database entries:
#   - enemy "City Guard" (a <df_class: Knight> human, scales to the player),
#   - troop "CRIME: City Guards" (two guards),
#   - common event "CRIME: Guard Battle" (the Resist branch of an arrest; a
#     real battle must be an event command, so df_arrest reserves this).
# Rerunnable; finds entries by name. Editor must be closed.
#   bash tools/datatool.sh tools/data/make_crime.rb

eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")
L = DF::DataTool

enemies = load_data("Data/Enemies.rvdata2")
troops  = load_data("Data/Troops.rvdata2")
commons = load_data("Data/CommonEvents.rvdata2")

backup_once(["Data/Enemies.rvdata2", "Data/Troops.rvdata2", "Data/CommonEvents.rvdata2"], "before-crime")

#--- City Guard enemy (mirrors the human-enemy pattern in make_privateers_hold) ---
GUARD_NAME = "City Guard"
gid = (1...enemies.size).find { |k| enemies[k] && enemies[k].name == GUARD_NAME } || enemies.size
e = enemies[gid] || RPG::Enemy.new
e.id, e.name = gid, GUARD_NAME
e.battler_name, e.battler_hue = "Warrior_m", 0
e.params = [40, 0, 55, 55, 45, 45, 55, 50]
e.exp, e.gold = 0, 20
e.drop_items = Array.new(3) { RPG::Enemy::DropItem.new }
a = RPG::Enemy::Action.new
a.skill_id, a.rating = 1, 5
e.actions = [a]
f = RPG::BaseItem::Feature
e.features = [f.new(22, 0, 0.95), f.new(22, 1, 0.05), f.new(31, 1, 0)]
e.note = "<df_class: Knight>\n<df_damage: 2-12>\nCity guard (make_crime.rb)."
enemies[gid] = e

#--- "CRIME: City Guards" troop (two guards) ---
TROOP_NAME = "CRIME: City Guards"
tid = db_slot(troops, TROOP_NAME)
tid = troops.size if tid <= 1 && !(troops[tid] && troops[tid].name == TROOP_NAME)
tpl = troops[13] && troops[13].members[0]
basex, basey = tpl ? [tpl.x, tpl.y] : [272, 252]
t = RPG::Troop.new
t.id, t.name = tid, TROOP_NAME
t.members = [-60, 60].map do |dx|
  m = RPG::Troop::Member.new
  m.enemy_id = gid
  m.x, m.y = basex + dx, basey
  m
end
troops[tid] = t

#--- "CRIME: Guard Battle" common event (the Resist branch) ---
CE_NAME = "CRIME: Guard Battle"
cid = (1...commons.size).find { |k| commons[k] && commons[k].name == CE_NAME }
unless cid
  cid = (1...commons.size).find { |k| commons[k].nil? || commons[k].name.empty? } || commons.size
end
commons[cid] ||= RPG::CommonEvent.new
ce = commons[cid]
ce.id, ce.name = cid, CE_NAME
ce.trigger, ce.switch_id = 0, 1
el = EventList.new
el.battle(tid,
  lambda { el.script("df_crime_resist_result(true)") },
  lambda { el.script("df_crime_resist_result(false)") })
ce.list = el.finish
commons[cid] = ce

save_data(enemies, "Data/Enemies.rvdata2")
save_data(troops,  "Data/Troops.rvdata2")
save_data(commons, "Data/CommonEvents.rvdata2")

L.log("crime: enemy #{gid} #{GUARD_NAME}, troop #{tid} #{TROOP_NAME}, common event #{cid} #{CE_NAME}")
