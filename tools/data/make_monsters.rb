# Adds Daggerfall's monsters (DF::MONSTERS) as enemies FIRST_ENEMY.. and tier
# troops FIRST_TROOP.. . Rerunnable: only overwrites blank slots or slots with
# the same name; backs up both files. Editor must be closed.
#   bash tools/datatool.sh tools/data/make_monsters.rb
#
# Params: MHP = middle of the HP range (each spawn rolls the range),
# ATK=STR DEF=END MAT=INT MDF=WIL AGI=SPD LUK=LUC. Battlers are RTP placeholders.

FIRST_ENEMY = 25
FIRST_TROOP = 11
L = DF::DataTool

BATTLERS = {
  "Rat" => ["Rat", 0], "Imp" => ["Imp", 0], "Spriggan" => ["Plant", 0], "Giant Bat" => ["Bat", 0],
  "Grizzly Bear" => ["Behemoth", 0], "Sabertooth Tiger" => ["Kerberos", 0], "Spider" => ["Spider", 0],
  "Orc" => ["Orc", 0], "Centaur" => ["Minotaur", 0], "Werewolf" => ["Werewolf", 0], "Nymph" => ["Fairy", 0],
  "Slaughterfish" => ["Sahagin", 0], "Orc Sergeant" => ["Orc", 40], "Harpy" => ["Garuda", 0],
  "Wereboar" => ["Werewolf", 200], "Skeletal Warrior" => ["Skeleton", 0], "Giant" => ["Ogre", 0],
  "Zombie" => ["Zombie", 0], "Ghost" => ["Ghost", 0], "Mummy" => ["Zombie", 60],
  "Giant Scorpian" => ["Scorpion", 0], "Orc Shaman" => ["Orc", 120], "Gargoyle" => ["Gargoyle", 0],
  "Wraith" => ["Death", 0], "Orc Warlord" => ["Orc", 300], "Frost Daedra" => ["Icelady", 0],
  "Fire Daedra" => ["Ifrit", 0], "Daedroth" => ["Demon", 0], "Vampire" => ["Vampire", 0],
  "Daedra Seducer" => ["Succubus", 0], "Vampire Ancient" => ["Vampire", 180],
  "Daedra Lord" => ["Darklord", 0], "Lich" => ["Evilking", 0], "Ancient Lich" => ["Evilking", 150],
  "Dragonling" => ["Dragon", 0], "Fire Atronach" => ["Firespirit", 0], "Iron Atronach" => ["Puppet", 0],
  "Flesh Atronach" => ["Puppet", 90], "Ice Atronach" => ["Icelady", 200], "Dreugh" => ["Sahagin", 120],
  "Lamia" => ["Lamia", 0],
}

TROOPS = [
  ["DF T1: Rat x2", ["Rat", "Rat"]], ["DF T1: Giant Bat, Rat", ["Giant Bat", "Rat"]], ["DF T1: Imp", ["Imp"]],
  ["DF T2: Orc x2", ["Orc", "Orc"]], ["DF T2: Spider, Giant Bat", ["Spider", "Giant Bat"]],
  ["DF T2: Grizzly Bear", ["Grizzly Bear"]],
  ["DF T3: Orc Sergeant, Orc x2", ["Orc", "Orc Sergeant", "Orc"]],
  ["DF T3: Skeletal Warrior x2", ["Skeletal Warrior", "Skeletal Warrior"]], ["DF T3: Zombie", ["Zombie"]],
  ["DF T4: Orc Shaman, Orc Sergeant", ["Orc Sergeant", "Orc Shaman"]], ["DF T4: Mummy, Ghost", ["Mummy", "Ghost"]],
  ["DF T4: Gargoyle", ["Gargoyle"]],
  ["DF T5: Daedroth", ["Daedroth"]], ["DF T5: Vampire, Wraith", ["Wraith", "Vampire"]], ["DF T5: Lich", ["Lich"]],
]

ELEMENT = { :fire => "Fire", :frost => "Ice", :shock => "Lightning", :magic => "Arcane" }
STATE   = { :poison => "Poison", :paralysis => "Paralysis" }
RATE    = { :resistant => 0.5, :immune => 0.0, :low_tolerance => 1.5, :critical_weakness => 2.0 }
F = RPG::BaseItem::Feature

enemies = load_data("Data/Enemies.rvdata2")
troops  = load_data("Data/Troops.rvdata2")
system  = load_data("Data/System.rvdata2")
states  = load_data("Data/States.rvdata2")
state_id = lambda { |n| (1...states.size).find { |i| states[i] && states[i].name == n } }

names = DF::MONSTERS.keys
raise "not enough enemy slots" if FIRST_ENEMY + names.size > enemies.size
names.each_with_index do |n, i|
  e = enemies[FIRST_ENEMY + i]
  raise "enemy slot #{FIRST_ENEMY + i} holds #{e.name.inspect}" if e && !e.name.empty? && e.name != n
end
TROOPS.each_with_index do |(n, _), i|
  t = troops[FIRST_TROOP + i]
  raise "troop slot #{FIRST_TROOP + i} holds #{t.name.inspect}" if t && !t.name.empty? && t.name != n
end

Dir.mkdir("backups") unless File.directory?("backups")
%w(Enemies Troops).each do |f|
  File.open("backups/#{f}.before-df-monsters.rvdata2", "wb") { |o| o.write(File.binread("Data/#{f}.rvdata2")) }
end

ids = {}
DF::MONSTERS.each_with_index do |(name, m), i|
  id = FIRST_ENEMY + i
  e = enemies[id] || RPG::Enemy.new
  e.id = id
  e.name = name
  e.battler_name, e.battler_hue = BATTLERS[name] || ["Slime", 0]
  str, int, wil, agi, en, per, spd, luc = m[:attrs]
  e.params = [(m[:hp][0] + m[:hp][1]) / 2, 0, str, en, int, wil, spd, luc]
  e.exp = 0
  e.gold = 0
  e.drop_items = Array.new(3) { RPG::Enemy::DropItem.new }
  a = RPG::Enemy::Action.new
  a.skill_id = 1
  a.rating = 5
  e.actions = [a]
  feats = [F.new(22, 0, 0.95), F.new(22, 1, 0.05), F.new(31, 1, 0)]
  m[:tol].each do |eff, level|
    if ELEMENT[eff] && (eid = system.elements.index(ELEMENT[eff]))
      feats << F.new(11, eid, RATE[level])
    elsif STATE[eff] && (sid = state_id.call(STATE[eff]))
      feats << (level == :immune ? F.new(14, sid, 0) : F.new(13, sid, RATE[level]))
    end
  end
  e.features = feats
  e.note = "<df_monster: #{name}>\nDaggerfall monster ##{m[:id]}, level #{m[:level]}. Battler is an RTP placeholder."
  enemies[id] = e
  ids[name] = id
end

TROOPS.each_with_index do |(tname, members), i|
  id = FIRST_TROOP + i
  t = troops[id] || RPG::Troop.new
  t.id = id
  t.name = tname
  step = 544 / (members.size + 1)
  t.members = members.each_with_index.map do |n, j|
    mem = RPG::Troop::Member.new
    mem.enemy_id = ids.fetch(n)
    mem.x = step * (j + 1)
    mem.y = 288
    mem
  end
  t.pages = [RPG::Troop::Page.new] if t.pages.nil? || t.pages.empty?
  troops[id] = t
  L.log("troop #{id}: #{tname} -> #{t.members.map { |x| x.enemy_id }.inspect}")
end

save_data(enemies, "Data/Enemies.rvdata2")
save_data(troops, "Data/Troops.rvdata2")
L.log("saved #{names.size} enemies (#{FIRST_ENEMY}-#{FIRST_ENEMY + names.size - 1}) and #{TROOPS.size} troops " \
      "(#{FIRST_TROOP}-#{FIRST_TROOP + TROOPS.size - 1}); backups in backups/")
