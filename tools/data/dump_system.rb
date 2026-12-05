L = DF::DataTool
s = load_data("Data/System.rvdata2")
L.log("elements=#{s.elements.inspect}")
st = load_data("Data/States.rvdata2")
st.each_with_index { |x, i| L.log("state #{i}: #{x.name}") if x && i < 30 }
sk = load_data("Data/Skills.rvdata2")
L.log("skills: #{sk.compact.size} defined, first: #{sk.compact.first(12).map { |x| [x.id, x.name, x.stype_id] }.inspect}")
