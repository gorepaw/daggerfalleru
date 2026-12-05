#==============================================================================
# ** Combat formulas  (Daggerfalleru)
#------------------------------------------------------------------------------
#  Daggerfall's to-hit and damage for every physical HP-damage skill
#  (Attack and any physical skill). The skill's own formula box is ignored;
#  <df_damage_mult: 1.5> on a skill scales the result. Magic, items and
#  healing keep VX Ace's formulas. Reference: Daggerfall Unity FormulaHelper.cs.
#
#  To hit (percent, clamped 3–97):
#    attacker's weapon skill (Hand-to-Hand unarmed)
#    + target armor at a random body part (100 unarmored; lower is better)
#    + (attacker LUC - target LUC) / 10 + (attacker AGI - target AGI) / 10
#    - target Dodging / 4
#    + Critical Strike / 10 if a Critical Strike roll succeeds
#    + attacker level if the class is expert with the weapon
#    + weapon material * 10   (iron -1 … daedric 6)
#    + 40 if the target is a monster, then - 50
#  Damage on a hit:
#    weapon dice + (STR - 50) / 5 + material modifier
#    + (level / 3 + 1) if expert; hand-to-hand dice (skill/10+1)..(skill/5+1)
#    +/- level vs enemy groups the class has a bonus/phobia against
#    0 if the weapon's material is below the monster's minimum (e.g. silver)
#  Monsters roll up to 3 attacks; each lands on a 50% roll plus a to-hit roll.
#  VX Ace guard and physical damage rate (PDR) still apply afterwards.
#
#  Actors: skills from skills.rb, STR/LUC = the class's base ATK/LUK (equipment
#  params don't count), AGI = <df_agility> from the
#  class note (rises to 100 by level 99), armor from equipment:
#    helm -> head; body armor -> arms, chest, legs, feet (stands in for the full
#    suit); shields by type (buckler 1: left arm + hands; round/kite 2/3: + legs;
#    tower 4: + head). Body armor value by material: leather 3, chain 6, iron 7,
#    steel/silver 9, elven 11, dwarven 13, mithril/adamantium 15, ebony 17,
#    orcish 19, daedric 21. Weapon dice and material come from the item name
#    ("Iron Longsword"); override with <df_damage: 2-16> <df_material: Ebony>,
#    armor with <df_armor: 9> <df_parts: head, chest>.
#  Enemies: <df_monster: Rat> uses DF::MONSTERS (random HP from its range, skills
#    level*5+30, armor value*5, 1–3 attacks). <df_class: Warrior> is a human
#    enemy at the party leader's level. Anything else is derived from its
#    params: <df_level: n> (default 1), damage 1..ATK/4, armor 60 - DEF.
#==============================================================================

module DF
  module Combat
    BODY_ROLL = [0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 6]
    HEAD, RIGHT_ARM, LEFT_ARM, CHEST, HANDS, LEGS, FEET = 0, 1, 2, 3, 4, 5, 6
    PART_NAMES = %w(head right_arm left_arm chest hands legs feet)

    # Order = Daggerfall WeaponMaterialTypes (iron 0 … daedric 9).
    MATERIALS = %w(iron steel silver elven dwarven mithril adamantium ebony orcish daedric)
    WEAPON_MATERIAL_MOD = [-1, 0, 0, 1, 2, 3, 3, 4, 5, 6]
    ARMOR_MATERIAL_VALUE = { "leather" => 3, "chain" => 6, "iron" => 7, "steel" => 9,
      "silver" => 9, "elven" => 11, "dwarven" => 13, "mithril" => 15, "adamantium" => 15,
      "ebony" => 17, "orcish" => 19, "daedric" => 21 }

    # Weapon base damage, longest name first so "Dai-Katana" beats "Katana".
    WEAPONS = [
      ["dai-katana", 3, 21], ["dai katana", 3, 21], ["wakazashi", 1, 10],
      ["shortsword", 1, 8], ["short sword", 1, 8], ["broadsword", 1, 12],
      ["longsword", 2, 16], ["long sword", 2, 16], ["claymore", 2, 18],
      ["warhammer", 3, 18], ["war hammer", 3, 18], ["battleaxe", 2, 12],
      ["battle axe", 2, 12], ["war axe", 2, 16], ["long bow", 4, 18], ["longbow", 4, 18],
      ["short bow", 4, 16], ["shortbow", 4, 16], ["dagger", 1, 6], ["tanto", 1, 8],
      ["saber", 3, 12], ["katana", 3, 16], ["staff", 1, 8], ["mace", 1, 12],
      ["flail", 2, 14], ["axe", 2, 12], ["bow", 4, 16],
    ]
    SHIELDS = { "buckler" => [1, [LEFT_ARM, HANDS]],
                "round shield" => [2, [LEFT_ARM, HANDS, LEGS]],
                "kite shield" => [3, [LEFT_ARM, HANDS, LEGS]],
                "tower shield" => [4, [HEAD, LEFT_ARM, HANDS, LEGS]] }
    ETYPE_PARTS = { 2 => [HEAD], 3 => [RIGHT_ARM, LEFT_ARM, CHEST, LEGS, FEET] }

    PROF_BY_SKILL = { 28 => :short_blade, 29 => :long_blade, 30 => :hand_to_hand,
                      31 => :axe, 32 => :blunt, 33 => :missile }
    MONSTER_HIT_BONUS = 40
    MONSTER_ATTACK_CHANCE = 50   # Daggerfall's "reflexes" roll for each monster attack

    def self.applies?(item)
      item.is_a?(RPG::Skill) && item.physical? && item.damage.type == 1
    end

    def self.note_value(obj, tag)
      obj && obj.note =~ /<#{tag}:\s*([^>]+)>/i ? $1.strip : nil
    end

    def self.range(text)
      text =~ /(-?\d+)\s*-\s*(-?\d+)/ ? [$1.to_i, $2.to_i] : nil
    end

    def self.roll(min, max); min + rand([max - min + 1, 1].max); end
    def self.material_index(name); MATERIALS.index(name.to_s.downcase); end

    #--- items --------------------------------------------------------------
    def self.weapon_material(w)
      tag = note_value(w, "df_material")
      return material_index(tag) || 1 if tag
      MATERIALS.each_with_index { |m, i| return i if w.name.downcase.include?(m) }
      1   # steel: no modifier
    end

    def self.weapon_damage_range(w)
      r = range(note_value(w, "df_damage").to_s)
      return r if r
      n = w.name.downcase
      hit = WEAPONS.find { |key, _, _| n.include?(key) }
      hit ? [hit[1], hit[2]] : [1, 6]
    end

    # [armor value, parts] for one equipped armor.
    def self.armor_coverage(a)
      parts = note_value(a, "df_parts")
      parts = parts.split(",").map { |p| PART_NAMES.index(p.strip.downcase) }.compact if parts
      av = note_value(a, "df_armor")
      atype = $data_system.armor_types[a.atype_id].to_s.downcase
      if SHIELDS[atype]
        sv, sp = SHIELDS[atype]
        return [av ? av.to_i : sv, parts || sp]
      end
      unless av
        n = a.name.downcase
        av = ARMOR_MATERIAL_VALUE[atype]
        av ||= ARMOR_MATERIAL_VALUE.find { |m, _| n.include?(m) }.to_a[1] if atype != "clothes"
      end
      [av.to_i, parts || ETYPE_PARTS[a.etype_id] || []]
    end

    #--- the formulas ---------------------------------------------------------
    def self.hit_chance(attacker, target)
      skill_id = attacker.df_attack_skill
      chance = attacker.df_skill_value(skill_id)
      chance += target.df_armor_at(BODY_ROLL[rand(BODY_ROLL.size)])
      chance += (attacker.df_luck - target.df_luck) / 10
      chance += (attacker.df_agility - target.df_agility) / 10
      chance -= target.df_skill_value(20) / 4                       # Dodging
      crit = attacker.df_skill_value(34)                             # Critical Strike
      chance += crit / 10 if rand(100) < crit
      chance += attacker.df_level if attacker.df_expert?(skill_id)
      w = attacker.df_weapon
      chance += WEAPON_MATERIAL_MOD[weapon_material(w)] * 10 if w
      chance += MONSTER_HIT_BONUS if target.df_monster?
      chance -= 50
      [[chance, 3].max, 97].min
    end

    def self.hit?(attacker, target); rand(100) < hit_chance(attacker, target); end

    def self.damage_mod(strength); ((strength - 50) / 5.0).floor; end

    # Damage for a hit that already landed (single-attack attackers).
    def self.weapon_damage(attacker, target)
      w = attacker.df_weapon
      skill_id = attacker.df_attack_skill
      if w
        return 0 if target.df_min_metal > weapon_material(w)
        min, max = weapon_damage_range(w)
        dmg = roll(min, max) + WEAPON_MATERIAL_MOD[weapon_material(w)]
      else
        min, max = attacker.df_unarmed_range
        dmg = roll(min, max)
      end
      dmg += damage_mod(attacker.df_strength) if attacker.actor? || w
      dmg += attacker.df_level / 3 + 1 if attacker.df_expert?(skill_id)
      dmg = 0 if dmg < 1
      dmg + group_bonus(attacker, target)
    end

    # Monsters: each listed attack lands on a 50% roll and a to-hit roll.
    def self.monster_damage(attacker, target)
      attacker.df_attacks.inject(0) do |sum, (min, max)|
        next sum unless max > 0 && rand(100) < MONSTER_ATTACK_CHANCE && hit?(attacker, target)
        sum + roll(min, max)
      end
    end

    def self.group_bonus(attacker, target)
      group = target.df_group
      return 0 unless group
      bonus = attacker.df_career_info[:bonus_vs] || []
      phobia = attacker.df_career_info[:phobia] || []
      lv = attacker.df_level
      (bonus.include?(group) ? lv : 0) - (phobia.include?(group) ? lv : 0)
    end
  end
end

#--- common battler interface -----------------------------------------------
class Game_Battler
  def df_level; 1; end
  def df_luck; luk; end
  def df_agility; agi; end
  def df_strength; atk; end
  def df_weapon; nil; end
  def df_attack_skill; 30; end
  def df_skill_value(id); [[df_level * 5 + 30, 100].min, 0].max; end
  def df_armor_at(part); 100; end
  def df_monster?; false; end
  def df_min_metal; -1; end
  def df_group; nil; end
  def df_career_info; {}; end
  def df_expert?(skill_id)
    prof = DF::Combat::PROF_BY_SKILL[skill_id]
    prof && (df_career_info[:expert_weapons] || []).include?(prof)
  end
  def df_multi_attack?; false; end
  def df_unarmed_range
    s = df_skill_value(30)
    [s / 10 + 1, s / 5 + 1]
  end

  alias df_combat_item_hit item_hit
  def item_hit(user, item)
    return df_combat_item_hit(user, item) unless DF::Combat.applies?(item)
    return 1.0 if user.df_multi_attack?   # each monster attack rolls its own hit
    DF::Combat.hit?(user, self) ? 1.0 : 0.0
  end

  alias df_combat_item_eva item_eva
  def item_eva(user, item)
    DF::Combat.applies?(item) ? 0.0 : df_combat_item_eva(user, item)
  end

  alias df_combat_item_cri item_cri
  def item_cri(user, item)
    DF::Combat.applies?(item) ? 0.0 : df_combat_item_cri(user, item)
  end

  alias df_combat_make_damage_value make_damage_value
  def make_damage_value(user, item)
    return df_combat_make_damage_value(user, item) unless DF::Combat.applies?(item)
    if user.df_multi_attack?
      value = DF::Combat.monster_damage(user, self)
      if value <= 0
        @result.missed = true
        return @result.make_damage(0, item)
      end
    else
      value = DF::Combat.weapon_damage(user, self)
    end
    mult = DF::Combat.note_value(item, "df_damage_mult")
    value *= mult.to_f if mult
    value *= pdr
    value = apply_guard(value)
    @result.make_damage(value.round, item)
  end

  alias df_combat_item_effect_apply item_effect_apply
  def item_effect_apply(user, item, effect)
    return if DF::Combat.applies?(item) && @result.missed
    df_combat_item_effect_apply(user, item, effect)
  end
end

class Game_Actor
  def df_level; @level; end
  # Attributes come from the class (base params), not equipment bonuses.
  def df_luck; param_base(7); end
  def df_strength; param_base(2); end
  def df_weapon; weapons[0]; end
  def df_attack_skill; df_weapon_skill; end
  def df_skill_value(id); df_skill(id); end
  def df_career_info; df_career; end

  def df_agility
    base = (self.class.note =~ /<df_agility:\s*(\d+)>/i) ? $1.to_i : 50
    (base + (100 - base) * (@level - 1) / 98.0).round
  end

  def df_armor_at(part)
    av = 0
    armors.each do |a|
      v, parts = DF::Combat.armor_coverage(a)
      av += v if parts.include?(part)
    end
    100 - av * 5
  end
end

class Game_Enemy
  def df_monster_data
    return @df_monster if defined?(@df_monster)
    name = DF::Combat.note_value(enemy, "df_monster")
    @df_monster = name && (DF::MONSTERS[name] || DF::MONSTERS.find { |k, _| k.downcase == name.downcase }.to_a[1])
  end

  def df_class_name; DF::Combat.note_value(enemy, "df_class"); end

  def df_level
    m = df_monster_data
    return m[:level] if m
    return ($game_party.leader ? $game_party.leader.level : 1) if df_class_name
    (DF::Combat.note_value(enemy, "df_level") || 1).to_i
  end

  def df_monster?; !df_class_name; end

  def df_attrs
    m = df_monster_data
    return m[:attrs] if m
    (DF::Skills.career(df_class_name.to_s) || {})[:attrs]
  end
  def df_luck;     (a = df_attrs) ? a[7] : luk; end
  def df_agility;  (a = df_attrs) ? a[3] : agi; end
  def df_strength; (a = df_attrs) ? a[0] : atk; end

  def df_armor_at(part)
    m = df_monster_data
    return m[:armor] * 5 if m
    return 60 if df_class_name   # Daggerfall caps human enemies' armor at 60
    60 - self.def
  end

  def df_min_metal
    m = df_monster_data
    m ? (DF::Combat.material_index(m[:min_metal]) || -1) : -1
  end

  def df_group
    m = df_monster_data
    return m[:group] if m && m[:group] != :none
    df_class_name ? :humanoid : nil
  end

  def df_career_info; df_class_name ? (DF::Skills.career(df_class_name) || {}) : {}; end
  def df_multi_attack?; !df_monster_data.nil?; end

  def df_attacks
    m = df_monster_data
    return m[:damage] if m
    r = DF::Combat.range(DF::Combat.note_value(enemy, "df_damage").to_s)
    [r || [1, [atk / 4, 2].max]]
  end

  # Untagged and class enemies hit with their single attack range.
  def df_unarmed_range; df_attacks.first; end

  # Random max HP per spawn: monster range, or Daggerfall's class roll.
  alias df_combat_initialize initialize
  def initialize(index, enemy_id)
    df_combat_initialize(index, enemy_id)
    if (m = df_monster_data)
      @df_mhp = DF::Combat.roll(*m[:hp])
    elsif (c = DF::Skills.career(df_class_name.to_s))
      @df_mhp = 10
      df_level.times { @df_mhp += DF::Combat.roll(1, c[:hp_per_level]) }
    end
    @hp = mhp
  end

  alias df_combat_param_base param_base
  def param_base(param_id)
    return @df_mhp if param_id == 0 && @df_mhp
    df_combat_param_base(param_id)
  end
end
