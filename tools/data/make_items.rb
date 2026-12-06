# Completes the weapon / armor / consumable roster across the full Daggerfall
# material ladder (iron -> daedric), so every monster's <min_metal> gate has a
# purchasable weapon tier and shops have gear to stock for the economy pass.
#
# What it does (rerunnable; finds entries by name, so reruns reuse slots):
#   - Weapons: for each of the 12 existing weapon TYPES (Iron slots 1-12 are the
#     templates), generates "<Material> <Type>" for silver..daedric by cloning
#     the iron template and scaling atk/price. Iron & Steel are left untouched.
#     Combat reads material + dice from the NAME, so no <df_damage> is needed
#     (except Battleaxe, which shares the Axe keyword -> gets <df_damage: 2-16>
#     so it hits harder; applied to every battleaxe incl. iron/steel).
#   - Armor: fixes the broken Steel Helm / Steel Cuirass (Equip/Armor type were
#     unset) and renames the misspelled "Chain Curiass" -> "Chain Cuirass".
#     Generates helm + cuirass + buckler/round/tower shields for silver..daedric
#     by cloning the iron templates and scaling def/price. Combat reads a metal
#     helm/cuirass armour value from the material word in the NAME (atype Plate).
#   - Consumables: adds a small health/magicka potion ladder (clones item 1).
#
# Editor must be closed.  bash tools/datatool.sh tools/data/make_items.rb

eval(File.open("tools/data/map_lib.rb", "r:UTF-8") { |f| f.read }, TOPLEVEL_BINDING, "tools/data/map_lib.rb")
L = DF::DataTool

weapons = load_data("Data/Weapons.rvdata2")
armors  = load_data("Data/Armors.rvdata2")
items   = load_data("Data/Items.rvdata2")

backup_once(["Data/Weapons.rvdata2", "Data/Armors.rvdata2", "Data/Items.rvdata2"], "before-items")

# Daggerfall WeaponMaterialTypes order; index drives the stat scaling.
MATERIALS   = %w(iron steel silver elven dwarven mithril adamantium ebony orcish daedric)
NEW_METALS  = %w(silver elven dwarven mithril adamantium ebony orcish daedric)
PRICE_MULT  = { "iron" => 1, "steel" => 2, "silver" => 3, "elven" => 4, "dwarven" => 6,
                "mithril" => 8, "adamantium" => 10, "ebony" => 13, "orcish" => 16, "daedric" => 20 }

def clone_entry(src); Marshal.load(Marshal.dump(src)); end

def find_named(list, name)
  (1...list.size).find { |k| list[k] && list[k].name == name }
end

made_w = made_a = made_i = 0

#============================================================================
# Weapons: silver..daedric for each of the 12 iron templates (slots 1-12).
#============================================================================
# Make every battleaxe hit as Daggerfall's War Axe (2-16); it otherwise shares
# the "axe" dice. Applies to the iron/steel originals too (closes editor to-do).
weapons.each do |w|
  next unless w && w.name =~ /Battleaxe\z/
  w.note = "<df_damage: 2-16>" unless w.note.to_s.include?("df_damage")
end

(1..12).each do |base_id|
  tmpl = weapons[base_id]
  raise "weapon template #{base_id} missing" unless tmpl
  type_name = tmpl.name.sub(/^Iron\s+/, "")
  NEW_METALS.each do |mat|
    mi   = MATERIALS.index(mat)
    name = "#{mat.capitalize} #{type_name}"
    id   = db_slot(weapons, name)
    w = clone_entry(tmpl)
    w.id        = id
    w.name      = name
    w.price     = tmpl.price * PRICE_MULT[mat]
    w.params[2] = tmpl.params[2] + mi * 6     # display attack; combat uses dice
    # keep template note (df_damage for battleaxes), else blank
    weapons[id] = w
    made_w += 1
  end
end

#============================================================================
# Armor: fix the two broken Steel pieces, correct the Chain spelling.
#============================================================================
if (sh = find_named(armors, "Steel Helm"))
  armors[sh].atype_id, armors[sh].etype_id = 4, 2   # Plate / Helm
  armors[sh].price = 30 if armors[sh].price.to_i <= 0   # was unset
end
if (sc = find_named(armors, "Steel Cuirass"))
  armors[sc].atype_id, armors[sc].etype_id = 4, 3   # Plate / Body
  armors[sc].price = 60 if armors[sc].price.to_i <= 0   # was unset
end
if (cc = find_named(armors, "Chain Curiass"))
  armors[cc].name = "Chain Cuirass"
end

# Helm (template Iron Helm) and Cuirass (template Iron Cuirass): metal ladder.
# Metal position: iron 0, steel 1, silver 2 ... daedric 9  -> def += pos*step.
{ "Helm" => 5, "Cuirass" => 10 }.each do |piece, step|
  tmpl = armors[find_named(armors, "Iron #{piece}")]
  raise "armor template Iron #{piece} missing" unless tmpl
  NEW_METALS.each do |mat|
    pos  = MATERIALS.index(mat)              # 2..9
    name = "#{mat.capitalize} #{piece}"
    id   = db_slot(armors, name)
    a = clone_entry(tmpl)
    a.id        = id
    a.name      = name
    a.atype_id  = 4                          # Plate (combat reads material from name)
    a.price     = tmpl.price * PRICE_MULT[mat]
    a.params[3] = tmpl.params[3] + pos * step
    armors[id]  = a
    made_a += 1
  end
end

# Shields (buckler/round/tower). Combat armour value is fixed by shield TYPE,
# so material only scales the displayed defence and the price.
[["Iron Buckler", "Buckler"], ["Iron Round Shield", "Round Shield"],
 ["Iron Tower Shield", "Tower Shield"]].each do |iron_name, type_word|
  tmpl = armors[find_named(armors, iron_name)]
  raise "shield template #{iron_name} missing" unless tmpl
  NEW_METALS.each do |mat|
    pos  = MATERIALS.index(mat)
    name = "#{mat.capitalize} #{type_word}"
    id   = db_slot(armors, name)
    a = clone_entry(tmpl)
    a.id        = id
    a.name      = name
    a.price     = tmpl.price * PRICE_MULT[mat]
    a.params[3] = tmpl.params[3] + pos        # small display bump
    armors[id]  = a
    made_a += 1
  end
end

#============================================================================
# Consumables: a health / magicka potion ladder (clones Potion of Minor Health).
#   effect code 11 = Recover HP (value2 = flat), code 12 = Recover MP.
#============================================================================
potion_tmpl = items[find_named(items, "Potion of Minor Health")]
raise "item template Potion of Minor Health missing" unless potion_tmpl

def set_recover(item, code, flat)
  e = RPG::UsableItem::Effect.new
  e.code, e.data_id, e.value1, e.value2 = code, 0, 0.0, flat.to_f
  item.effects = [e]
end

# name, price, [effect-code, flat], description
POTIONS = [
  ["Potion of Health",        150, [11, 150], "Recovers 150 HP."],
  ["Potion of Major Health",  450, [11, 400], "Recovers 400 HP."],
  ["Potion of Minor Magicka",  60, [12,  40], "Restores 40 Magicka."],
  ["Potion of Magicka",       180, [12, 120], "Restores 120 Magicka."],
]
POTIONS.each do |name, price, (code, flat), desc|
  id = db_slot(items, name)
  it = clone_entry(potion_tmpl)
  it.id, it.name, it.price, it.description = id, name, price, desc
  set_recover(it, code, flat)
  items[id] = it
  made_i += 1
end

# Elixir: full HP + MP restore.
elixir_id = db_slot(items, "Elixir")
elixir = clone_entry(potion_tmpl)
elixir.id, elixir.name, elixir.price = elixir_id, "Elixir", 1200
elixir.description = "Fully restores HP and Magicka."
e1 = RPG::UsableItem::Effect.new; e1.code, e1.data_id, e1.value1, e1.value2 = 11, 0, 1.0, 9999.0
e2 = RPG::UsableItem::Effect.new; e2.code, e2.data_id, e2.value1, e2.value2 = 12, 0, 1.0, 9999.0
elixir.effects = [e1, e2]
items[elixir_id] = elixir
made_i += 1

save_data(weapons, "Data/Weapons.rvdata2")
save_data(armors,  "Data/Armors.rvdata2")
save_data(items,   "Data/Items.rvdata2")

L.log("items: +#{made_w} weapons, +#{made_a} armor, +#{made_i} consumables " \
      "(ladder silver..daedric; Steel Helm/Cuirass fixed; Chain Cuirass renamed)")
