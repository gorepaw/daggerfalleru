# Read-only: actors, rat enemies/troops, and tile stats for Gothway Inn.
load_data("Data/Actors.rvdata2").each { |a| DF::DataTool.log("actor #{a.id} #{a.name} class #{a.class_id} lv #{a.initial_level} #{a.character_name}/#{a.character_index}") if a }
en = load_data("Data/Enemies.rvdata2")
en.each { |e| DF::DataTool.log("enemy #{e.id} #{e.name}") if e && e.name =~ /rat|bat|imp/i }
load_data("Data/Troops.rvdata2").each { |t| DF::DataTool.log("troop #{t.id} #{t.name}: #{t.members.map { |m| en[m.enemy_id].name }.inspect}") if t && t.id <= 13 }
m = load_data("Data/Map006.rvdata2")
ts = load_data("Data/Tilesets.rvdata2")[m.tileset_id]
counts = Hash.new(0)
(0...m.height).each { |y| (0...m.width).each { |x| counts[[m.data[x, y, 0], m.data[x, y, 1], m.data[x, y, 2]]] += 1 } }
counts.sort_by { |_, c| -c }.first(12).each { |k, c| DF::DataTool.log("tiles #{k.inspect} x#{c} flag0 #{ts.flags[k[0]].to_s(16)}") }
(0...m.height).each do |y|
  DF::DataTool.log((0...m.width).map { |x| t = m.data[x, y, 0]; ts.flags[t] & 0x0f == 0x0f ? "#" : (m.data[x,y,2] > 0 ? "o" : ".") }.join)
end
DF::DataTool.log("inn bgm #{m.bgm.name.inspect} autoplay #{m.autoplay_bgm}")
