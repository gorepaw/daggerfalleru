#==============================================================================
# ** Combat formula self-test (dev only)
#------------------------------------------------------------------------------
#  DF::CombatTest.run -> lines. Failures are logged as "COMBAT FAIL".
#  Also logs sampled hit chances and damage so balance changes are visible.
#==============================================================================

module DF
  module CombatTest
    def self.run
      @lines = []
      c = DF::Combat
      w = lambda { |n| $data_weapons.compact.find { |x| x.name == n } }
      a = lambda { |n| $data_armors.compact.find { |x| x.name == n } }

      if (x = w.call("Iron Longsword"))
        check("Iron Longsword dice", c.weapon_damage_range(x), [2, 16])
        check("Iron material mod", c::WEAPON_MATERIAL_MOD[c.weapon_material(x)], -1)
      end
      if (x = w.call("Steel Battleaxe"))
        # make_items.rb tags every battleaxe <df_damage: 2-16> (Daggerfall's
        # War Axe) so it hits harder than a plain Axe (which shares its keyword).
        check("Steel Battleaxe dice", c.weapon_damage_range(x), [2, 16])
        check("Steel material mod", c::WEAPON_MATERIAL_MOD[c.weapon_material(x)], 0)
      end
      x = a.call("Leather Cuirass"); check("Leather Cuirass", c.armor_coverage(x), [3, [1, 2, 3, 5, 6]]) if x
      x = a.call("Iron Helm");       check("Iron Helm", c.armor_coverage(x), [7, [0]]) if x
      x = a.call("Iron Tower Shield"); check("Tower Shield", c.armor_coverage(x), [4, [0, 2, 4, 5]]) if x
      x = a.call("Casual Clothes");  check("Clothes", c.armor_coverage(x)[0], 0) if x

      rat_id = $data_enemies.index { |e| e && e.note =~ /<df_monster:\s*Rat>/ }
      ghost_id = $data_enemies.index { |e| e && e.note =~ /<df_monster:\s*Ghost>/ }
      check("Rat enemy exists", !rat_id.nil?, true)
      return @lines unless rat_id

      rat = Game_Enemy.new(0, rat_id)
      check("Rat HP rolled in 9-16", (9..16).include?(rat.mhp), true)
      check("Rat armor 30", rat.df_armor_at(3), 30)
      check("Rat skills lv*5+30", rat.df_skill_value(30), 35)

      hero = Game_Actor.new($game_party.leader.id)
      bare = Game_Actor.new($game_party.leader.id)
      bare.instance_variable_get(:@equips).each_with_index { |e, i| e.object = nil if i > 0 }
      check("unarmored actor armor 100", bare.df_armor_at(3), 100)
      chances = Array.new(2000) { c.hit_chance(hero, rat) }
      avg = chances.inject(0) { |s, v| s + v } / chances.size.to_f
      check("hit chance within 3-97", chances.min >= 3 && chances.max <= 97, true)
      dmg = Array.new(2000) { c.weapon_damage(hero, rat) }
      @lines << format("sample: %s (%s, skill %d) vs Rat: hit %.1f%%, damage avg %.1f (%d-%d)",
                       hero.name, hero.df_weapon ? hero.df_weapon.name : "unarmed",
                       hero.df_skill(hero.df_attack_skill), avg,
                       dmg.inject(0) { |s, v| s + v } / 2000.0, dmg.min, dmg.max)
      rd = Array.new(2000) { c.monster_damage(rat, hero) }
      @lines << format("sample: Rat vs %s: damage per attack avg %.2f, max %d, misses %d%%",
                       hero.name, rd.inject(0) { |s, v| s + v } / 2000.0, rd.max,
                       rd.count(0) * 100 / 2000)

      plain = $data_enemies.index { |e| e && !e.name.empty? && e.note !~ /<df_/ }
      if plain
        en = Game_Enemy.new(0, plain)
        pd = Array.new(2000) { c.weapon_damage(en, hero) }
        @lines << format("sample: untagged %s (ATK %d) vs %s: damage on hit %d-%d, to hit avg %.1f%%",
                         en.name, en.atk, hero.name, pd.min, pd.max,
                         Array.new(2000) { c.hit_chance(en, hero) }.inject(0) { |s, v| s + v } / 2000.0)
      end

      if ghost_id && (iron = w.call("Iron Longsword"))
        ghost = Game_Enemy.new(0, ghost_id)
        check("Ghost needs silver", ghost.df_min_metal, c.material_index("silver"))
        hero.instance_variable_get(:@equips)[0].object = iron
        check("iron vs Ghost = 0 damage", Array.new(50) { c.weapon_damage(hero, ghost) }.max, 0)
      end
      @lines
    end

    def self.check(name, got, want)
      @lines << (got == want ? "combat ok: #{name}" :
                 "COMBAT FAIL: #{name}: got #{got.inspect}, want #{want.inspect}")
    end
  end
end
