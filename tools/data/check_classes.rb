L = DF::DataTool
cs = load_data("Data/Classes.rvdata2"); s = load_data("Data/System.rvdata2"); st = load_data("Data/States.rvdata2")
[1, 2, 5, 17, 19].each do |i|
  c = cs[i]
  f = c.features
  L.log("#{i} #{c.name}: stypes=#{f.select { |x| x.code == 41 }.map { |x| s.skill_types[x.data_id] }.inspect}")
  L.log("   weapons=#{f.select { |x| x.code == 51 }.map { |x| s.weapon_types[x.data_id] }.inspect} armor=#{f.select { |x| x.code == 52 }.map { |x| s.armor_types[x.data_id] }.inspect}")
  L.log("   elements=#{f.select { |x| x.code == 11 }.map { |x| [s.elements[x.data_id], x.value] }.inspect} states=#{f.select { |x| [13, 14].include?(x.code) }.map { |x| [x.code, st[x.data_id].name, x.value] }.inspect}")
  L.log("   note=#{c.note.gsub("\n", ' | ')}")
end
