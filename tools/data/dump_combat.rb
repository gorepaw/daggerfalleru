L = DF::DataTool
s = load_data("Data/System.rvdata2")
load_data("Data/Weapons.rvdata2").each { |w| next unless w && !w.name.empty?; L.log("weapon #{w.id} #{w.name} wtype=#{s.weapon_types[w.wtype_id]} params=#{w.params.inspect} note=#{w.note.inspect[0,60]}") }
load_data("Data/Armors.rvdata2").each { |a| next unless a && !a.name.empty?; L.log("armor #{a.id} #{a.name} atype=#{s.armor_types[a.atype_id]} etype=#{a.etype_id} params=#{a.params.inspect}") }
e = load_data("Data/Enemies.rvdata2"); L.log("enemies slots=#{e.size - 1}")
e.each { |x| next unless x && !x.name.empty?; L.log("enemy #{x.id} #{x.name} battler=#{x.battler_name} params=#{x.params.inspect} actions=#{x.actions.map { |a| a.skill_id }.inspect}") }
t = load_data("Data/Troops.rvdata2"); L.log("troops slots=#{t.size - 1}")
t.each { |x| next unless x && !x.name.empty?; L.log("troop #{x.id} #{x.name} members=#{x.members.map { |m| m.enemy_id }.inspect} pages=#{x.pages.size}") }
sk = load_data("Data/Skills.rvdata2")
[1, 2].each { |i| k = sk[i]; L.log("skill #{i} #{k.name} hit_type=#{k.hit_type} formula=#{k.damage.formula} type=#{k.damage.type} effects=#{k.effects.map { |f| [f.code, f.data_id] }.inspect}") }
L.log("etypes? terms=#{s.terms.etypes.inspect}")
