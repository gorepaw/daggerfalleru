#==============================================================================
# ** Item roster self-test (dev only)
#------------------------------------------------------------------------------
#  DF::ItemsTest.run -> lines. Read-only: inspects the database and the combat
#  name-parser. Failures are logged as "ITEMS FAIL".
#
#  Guards the material ladder the generator (tools/data/make_items.rb) builds:
#  every weapon type exists in every material, every monster <min_metal> gate
#  has a weapon that can beat it, the broken Steel armour is fixed, and the
#  consumable ladder restores what it claims.
#==============================================================================

module DF
  module ItemsTest
    TYPES = %w(Dagger Wakazashi Shortsword Longsword Broadsword Claymore
               Bow Staff Mace Warhammer Axe Battleaxe)
    MATS  = DF::Combat::MATERIALS   # iron .. daedric

    def self.run
      @lines = []
      begin
        completeness
        gating
        parsing
        armor
        consumables
      rescue => e
        check("no exception", "#{e.class}: #{e.message} #{e.backtrace[0]}", nil)
      end
      @lines
    end

    def self.wpn(name); (1...$data_weapons.size).map { |i| $data_weapons[i] }.find { |w| w && w.name == name }; end
    def self.arm(name); (1...$data_armors.size).map { |i| $data_armors[i] }.find { |a| a && a.name == name }; end
    def self.itm(name); (1...$data_items.size).map  { |i| $data_items[i]  }.find { |t| t && t.name == name }; end

    # Every type exists in every material, each a sane, purchasable weapon.
    def self.completeness
      missing = []
      TYPES.each do |t|
        MATS.each do |m|
          name = "#{m.capitalize} #{t}"
          w = wpn(name)
          missing << name unless w && w.price > 0 && w.params[2] > 0
        end
      end
      check("all 12 types x 10 materials present & priced", missing, [])
      check("weapon count (12 x 10)", TYPES.size * MATS.size, 120)
    end

    # Each monster min_metal gate has a weapon that can damage it (material
    # index >= the gate). The 0-damage rule is: df_min_metal > weapon_material.
    def self.gating
      gates = DF::MONSTERS.values.map { |h| h[:min_metal] }.uniq
      gates.each do |sym|
        next if sym == :none
        need = DF::Combat.material_index(sym)
        ok = (1...$data_weapons.size).any? do |i|
          w = $data_weapons[i]
          w && !w.name.empty? && w.price > 0 && DF::Combat.weapon_material(w) >= need
        end
        check("gate :#{sym} (>= idx #{need}) has a buyable weapon", ok, true)
      end
      # The hardest gate in the game is mithril; confirm a mithril+ weapon beats it.
      daed = wpn("Daedric Longsword")
      check("daedric beats mithril gate", DF::Combat.weapon_material(daed) >= DF::Combat.material_index(:mithril), true)
    end

    # The combat name-parser reads material and dice from the generated names.
    def self.parsing
      check("Iron material index 0",    DF::Combat.weapon_material(wpn("Iron Dagger")), 0)
      check("Silver material index 2",  DF::Combat.weapon_material(wpn("Silver Dagger")), 2)
      check("Daedric material index 9", DF::Combat.weapon_material(wpn("Daedric Longsword")), 9)
      check("Longsword dice 2-16",      DF::Combat.weapon_damage_range(wpn("Iron Longsword")), [2, 16])
      check("Axe dice 2-12",            DF::Combat.weapon_damage_range(wpn("Iron Axe")), [2, 12])
      check("Battleaxe bumped to 2-16", DF::Combat.weapon_damage_range(wpn("Daedric Battleaxe")), [2, 16])
      # Price rises monotonically up the ladder for a representative type.
      prices = MATS.map { |m| wpn("#{m.capitalize} Longsword").price }
      check("longsword prices monotonic", prices.each_cons(2).all? { |a, b| b > a }, true)
    end

    def self.armor
      sh = arm("Steel Helm"); sc = arm("Steel Cuirass")
      check("Steel Helm = Plate/Helm",   sh && [sh.atype_id, sh.etype_id], [4, 2])
      check("Steel Cuirass = Plate/Body", sc && [sc.atype_id, sc.etype_id], [4, 3])
      check("Steel Helm priced",   sh && sh.price > 0, true)
      check("Steel Cuirass priced", sc && sc.price > 0, true)
      check("Chain spelling fixed", arm("Chain Curiass").nil? && !arm("Chain Cuirass").nil?, true)
      # Metal helm/cuirass ladder present (silver..daedric), atype Plate.
      %w(silver elven dwarven mithril adamantium ebony orcish daedric).each do |m|
        %w(Helm Cuirass).each do |p|
          a = arm("#{m.capitalize} #{p}")
          check("#{m.capitalize} #{p} present (Plate)", a && a.atype_id, 4)
        end
      end
      # Combat reads the armour value from the material word in the name.
      check("Daedric Cuirass armour value 21", DF::Combat.armor_coverage(arm("Daedric Cuirass"))[0], 21)
      check("Silver Helm armour value 9",      DF::Combat.armor_coverage(arm("Silver Helm"))[0], 9)
      # Shield ladder.
      ts = arm("Daedric Tower Shield")
      check("Daedric Tower Shield = Tower", ts && ts.atype_id, 7)
    end

    def self.consumables
      h = itm("Potion of Health")
      check("Health potion recovers 150 HP", h && h.effects[0].code == 11 && h.effects[0].value2.to_i, 150)
      mp = itm("Potion of Minor Magicka")
      check("Magicka potion recovers MP (code 12)", mp && mp.effects[0].code, 12)
      el = itm("Elixir")
      check("Elixir restores HP and MP", el && el.effects.map { |e| e.code }.sort, [11, 12])
      check("Minor Health still present", !itm("Potion of Minor Health").nil?, true)
    end

    def self.check(name, got, want)
      @lines << (got == want ? "items ok: #{name}" :
                 "ITEMS FAIL: #{name}: got #{got.inspect}, want #{want.inspect}")
    end
  end
end
