# Read-only: ASCII view of one map (MAP_ID env or 3). Legend: ' ' empty, '.' floor, '#' blocked,
# letters = layer-2 objects, digits key the distinct floor ids.
mid = (ENV["MAP_ID"] || 3).to_i
m = load_data(sprintf("Data/Map%03d.rvdata2", mid))
ts = load_data("Data/Tilesets.rvdata2")[m.tileset_id]
xs = []; ys = []
m.height.times { |y| m.width.times { |x| if m.data[x, y, 0] != 0 then xs << x; ys << y; end } }
DF::DataTool.log("map #{mid} bbox x #{xs.min}..#{xs.max} y #{ys.min}..#{ys.max}")
objs = []
m.height.times { |y| m.width.times { |x| t = m.data[x, y, 2]; objs << "(#{x},#{y})=#{t} flag#{ts.flags[t]}" if t != 0 } }
DF::DataTool.log("layer2: " + objs.join(" "))
ids = Hash.new(0)
m.height.times { |y| m.width.times { |x| ids[m.data[x, y, 0]] += 1 } }
DF::DataTool.log("L0 ids: " + ids.sort.map { |k, v| "#{k}#{k >= 2048 ? "[k#{(k - 2048) / 48}s#{(k - 2048) % 48}]" : ''} f#{ts.flags[k]} x#{v}" }.join(", "))
DF::DataTool.log("     " + (xs.min..xs.max).map { |x| (x % 10).to_s }.join)
(ys.min..ys.max).each do |y|
  row = ""
  (xs.min..xs.max).each do |x|
    t = m.data[x, y, 0]; o = m.data[x, y, 2]
    c = if o != 0 then "O"
        elsif t == 0 then " "
        elsif t >= 2048 && (t - 2048) / 48 == 104 then "|"
        elsif ts.flags[t] & 0x0f == 0 then (t == 1569 ? "." : t == 1647 ? "," : "~")
        else "#"
        end
    row << c
  end
  DF::DataTool.log(sprintf("%3d  ", y) + row)
end
