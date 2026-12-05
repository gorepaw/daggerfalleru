# Prints classes and actors (read-only).
L = DF::DataTool
$data_classes = load_data("Data/Classes.rvdata2")
$data_system = load_data("Data/System.rvdata2")
$data_classes.each_with_index do |c, i|
  next unless c
  L.log("class #{i}: #{c.name.inspect} exp=#{c.exp_params.inspect} feats=#{c.features.map { |f| [f.code, f.data_id, f.value] }.inspect}")
  L.log("   learnings=#{c.learnings.map { |l| [l.level, l.skill_id] }.inspect} note=#{c.note.inspect[0, 80]}")
  L.log("   params lv1=#{(0..7).map { |p| c.params[p, 1] }.inspect} lv50=#{(0..7).map { |p| c.params[p, 50] }.inspect} lv99=#{(0..7).map { |p| c.params[p, 99] }.inspect}")
end
load_data("Data/Actors.rvdata2").each_with_index do |a, i|
  next unless a
  L.log("actor #{i}: #{a.name.inspect} class=#{a.class_id} lv=#{a.initial_level}-#{a.max_level} equips=#{a.equips.inspect}")
end
L.log("party=#{$data_system.party_members.inspect} skill_types=#{$data_system.skill_types.inspect} wtypes=#{$data_system.weapon_types.inspect} atypes=#{$data_system.armor_types.inspect}")
L.log("switches=#{$data_system.switches.size - 1} variables=#{$data_system.variables.size - 1}")
