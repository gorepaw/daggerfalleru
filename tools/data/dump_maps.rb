# Read-only: map list, start position, tilesets, a sample of each map's events.
infos = load_data("Data/MapInfos.rvdata2")
sys = load_data("Data/System.rvdata2")
DF::DataTool.log("start: map #{sys.start_map_id} (#{sys.start_x},#{sys.start_y}) party #{sys.party_members.inspect}")
DF::DataTool.log("switches #{sys.switches.size} vars #{sys.variables.size}")
infos.keys.sort.each do |id|
  i = infos[id]
  m = load_data(sprintf("Data/Map%03d.rvdata2", id))
  DF::DataTool.log("map #{id} #{i.name.inspect} parent #{i.parent_id} order #{i.order} #{m.width}x#{m.height} tileset #{m.tileset_id} events #{m.events.size} note #{m.note.inspect[0,60]} bgm #{m.bgm.name}")
  m.events.values.first(4).each do |e|
    pg = e.pages[0]
    DF::DataTool.log("   ev #{e.id} #{e.name.inspect} (#{e.x},#{e.y}) char #{pg.graphic.character_name}/#{pg.graphic.character_index} cmds #{pg.list.size}")
  end
end
load_data("Data/Tilesets.rvdata2").each_with_index do |t, i|
  next unless t && !t.name.empty?
  DF::DataTool.log("tileset #{i} #{t.name} mode #{t.mode} names #{t.tileset_names.inspect}")
end
ce = load_data("Data/CommonEvents.rvdata2")
ce.each { |c| DF::DataTool.log("common #{c.id} #{c.name}") if c && !c.name.empty? }
