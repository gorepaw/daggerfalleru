# Writes the 18 Daggerfall classes (DF::CAREERS) into Data/Classes.rvdata2,
# slots FIRST_ID.. in CLASS00–17 order. Rerunnable: it only overwrites slots
# that are blank or already hold the same class name, and backs up the file.
#   bash tools/datatool.sh tools/data/make_classes.rb      (editor closed)
#
# Mapping (see docs/systems.md):
#   params  ATK=STR DEF=END MAT=INT MDF=WIL AGI=SPD LUK=LUC, each rising
#           linearly from the class value at level 1 to 100 at level 99
#   MHP     25 + HP/level at level 1, then +0.75*HP/level + (END/10 - 5) per level
#   MMP     INT * spell point multiplier
#   equip   weapon/armor/shield types the class isn't forbidden
#   skill types  a type is added when the class has a matching skill
#   tolerances   resistant 50%, immune 0% (state resist), low tolerance 150%,
#                critical weakness 200%: fire/frost/shock/magic -> elements,
#                poison/paralysis -> states. Other DF data goes in the note.

FIRST_ID = 2
L = DF::DataTool
classes = load_data("Data/Classes.rvdata2")
system  = load_data("Data/System.rvdata2")

WTYPE = { "Axe" => :axe, "Short Blade" => :short_blade, "Long Blade" => :long_blade,
          "Blunt" => :blunt, "Staff" => :blunt, "Bow" => :missile }
ATYPE = { "Clothes" => nil, "Leather" => :leather, "Chain" => :chain, "Plate" => :plate,
          "Buckler" => :buckler, "Round Shield" => :round_shield, "Tower Shield" => :tower_shield }
STYPE = { "Communication" => :all, "Light Combat" => [28, 30], "Heavy Combat" => [29, 31, 32],
          "Ranged Combat" => [33], "Destruction Magic" => [22], "Restoration Magic" => [23],
          "Alteration Magic" => [25], "Illusion Magic" => [24], "Mysticism" => [27],
          "Thaumaturgy" => [26], "Sneak" => [16, 19], "Pickpocketing" => [15] }
ELEMENT = { :fire => "Fire", :frost => "Ice", :shock => "Lightning", :magic => "Arcane" }
STATE   = { :poison => "Poison", :paralysis => "Paralysis" }
RATE    = { :resistant => 0.5, :immune => 0.0, :low_tolerance => 1.5, :critical_weakness => 2.0 }

states = load_data("Data/States.rvdata2")
state_id = lambda { |n| (1...states.size).find { |i| states[i] && states[i].name == n } }
F = RPG::BaseItem::Feature

def grow(base, lv); (base + (100 - base) * (lv - 1) / 98.0).round; end

# Safety check before touching anything.
DF::CAREERS.keys.each_with_index do |name, i|
  c = classes[FIRST_ID + i]
  next if c.nil? || c.name.empty? || c.name == name
  raise "slot #{FIRST_ID + i} holds #{c.name.inspect}, not #{name.inspect}; not overwriting"
end

Dir.mkdir("backups") unless File.directory?("backups")
File.open("backups/Classes.before-df-classes.rvdata2", "wb") { |f| f.write(File.binread("Data/Classes.rvdata2")) }

DF::CAREERS.each_with_index do |(name, k), i|
  id = FIRST_ID + i
  c = classes[id] || RPG::Class.new
  c.id = id
  c.name = name
  c.exp_params = [30, 20, 30, 30]
  c.learnings = []
  str, int, wil, agi, en, per, spd, luc = k[:attrs]
  t = Table.new(8, 100)
  hp = 25.0 + k[:hp_per_level]
  (1..99).each do |lv|
    hp += 0.75 * k[:hp_per_level] + (grow(en, lv) / 10 - 5) if lv > 1
    t[0, lv] = [[hp.round, 1].max, 9999].min
    t[1, lv] = [(grow(int, lv) * k[:spell_points]).round, 9999].min
    t[2, lv] = grow(str, lv)
    t[3, lv] = grow(en, lv)
    t[4, lv] = grow(int, lv)
    t[5, lv] = grow(wil, lv)
    t[6, lv] = grow(spd, lv)
    t[7, lv] = grow(luc, lv)
  end
  c.params = t

  skills = k[:primary] + k[:major] + k[:minor]
  feats = [F.new(23, 0, 1.0), F.new(22, 0, 0.95), F.new(22, 1, 0.05), F.new(22, 2, 0.05)]
  system.skill_types.each_with_index do |n, sid|
    rule = STYPE[n]
    next if sid == 0 || rule.nil?
    feats << F.new(41, sid, 0) if rule == :all || !(rule & skills).empty?
  end
  system.weapon_types.each_with_index do |n, wid|
    prof = WTYPE[n]
    feats << F.new(51, wid, 0) if wid > 0 && prof && !k[:forbidden_weapons].include?(prof)
  end
  system.armor_types.each_with_index do |n, aid|
    next if aid == 0 || !ATYPE.key?(n)
    kind = ATYPE[n]
    ok = kind.nil? || !(k[:forbidden_armor] + k[:forbidden_shields]).include?(kind)
    feats << F.new(52, aid, 0) if ok
  end
  k[:tol].each do |eff, level|
    if ELEMENT[eff] && (eid = system.elements.index(ELEMENT[eff]))
      feats << F.new(11, eid, RATE[level])
    elsif STATE[eff] && (sid = state_id.call(STATE[eff]))
      feats << (level == :immune ? F.new(14, sid, 0) : F.new(13, sid, RATE[level]))
    end
  end
  c.features = feats

  note = ["<career: #{name}>", "Daggerfall class from CLASS#{format('%02d', i)}.CFG."]
  { :df_expert => :expert_weapons, :df_forbidden_materials => :forbidden_materials,
    :df_abilities => :abilities, :df_bonus_vs => :bonus_vs, :df_phobia => :phobia,
    :df_regeneration => :regeneration, :df_rapid_healing => :rapid_healing,
    :df_spell_absorption => :spell_absorption, :df_darkness_magery => :darkness_magery,
    :df_light_magery => :light_magery }.each do |tag, key|
    note << "<#{tag}: #{k[key].join(', ')}>" unless k[key].empty?
  end
  note << "<df_disease: #{k[:tol][:disease]}>" if k[:tol][:disease]
  note << "<df_agility: #{agi}> <df_personality: #{per}>"
  c.note = note.join("\n")
  classes[id] = c
  L.log(format("class %2d %-10s MHP %4d-%4d MMP %3d ATK %d DEF %d MAT %d MDF %d AGI %d LUK %d feats %d",
               id, name, t[0, 1], t[0, 99], t[1, 1], t[2, 1], t[3, 1], t[4, 1], t[5, 1], t[6, 1], t[7, 1],
               feats.size))
end

save_data(classes, "Data/Classes.rvdata2")
L.log("saved Data/Classes.rvdata2 (backup in backups/)")
