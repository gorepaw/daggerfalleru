#==============================================================================
# ** Skill progression self-test (dev only)
#------------------------------------------------------------------------------
#  DF::SkillsTest.run -> lines, before the auto battle (uses a throwaway actor).
#  DF::SkillsTest.after_battle -> lines, checks the real battle tallied skills.
#  Failures are logged as "SKILLS FAIL".
#==============================================================================

module DF
  module SkillsTest
    def self.run
      @lines = []
      s = DF::Skills
      c = DF::SkillConfig
      check("35 names", c::NAMES.size, 35)
      check("35 multipliers", c::ADVANCEMENT.size, 35)
      check("18 careers", DF::CAREERS.size, 18)
      check("Mage primaries", DF::CAREERS["Mage"][:primary].map { |i| c::NAMES[i] }.sort,
            ["Alteration", "Mysticism", "Thaumaturgy"])
      check("id lookup", s.id("long blade"), 29)
      names = DF::CAREERS.keys
      check("classes 2-19 are the careers", (2..19).map { |i| $data_classes[i].name }, names)
      check("class note resolves career", $data_classes[17].note[/<career:\s*([^>]+)>/i, 1], names[15])
      check("uses needed LB 30 lv1", s.uses_needed(30, 29, 1.0, 1), 25)
      check("uses needed Running 5 lv1", s.uses_needed(5, 21, 1.0, 1), 105)

      a = Game_Actor.new($game_party.leader.id)
      @lines << "test actor: #{a.name}, career #{a.df_career_name}, level #{a.level}"
      if a.level == 1
        check("start sum = sum", a.df_start_sum, a.df_level_sum)
        check("calc level 1", a.df_calc_level, 1)
      end
      pri = a.df_primary[0]
      check("primary in range", (28..31).include?(a.df_skills[pri]), true)

      before = a.df_skills[pri]
      need = s.uses_needed(before, pri, a.df_career[:advancement], a.level)
      a.df_tally(pri, need - 1)
      a.df_raise_skills
      check("no raise below need", a.df_skills[pri], before)
      a.df_tally(pri, 1)
      a.df_raise_skills
      check("raise at need", a.df_skills[pri], before + 1)
      check("uses reset", a.df_uses[pri], 0)

      lv = a.level
      a.df_set_skill(pri, a.df_skills[pri] + 15)
      a.df_check_level_up
      check("level up from skills", a.level > lv, true)

      a.gain_exp(100000)
      check("battle exp ignored", a.level, [a.df_calc_level, a.max_level].min)

      $game_temp.df_popups = []   # don't leak test popups into play
      @lines
    end

    def self.after_battle
      @lines = []
      a = $game_party.leader
      ws = a.df_weapon_skill
      @lines << "#{a.name} weapon skill #{DF::SkillConfig::NAMES[ws]}: uses #{a.df_uses[ws]}, " \
                "Critical Strike #{a.df_uses[34]}, Dodging #{a.df_uses[20]}, level #{a.level}"
      check("weapon skill tallied in battle", a.df_uses[ws] > 0, true)
      check("critical strike tallied", a.df_uses[34] > 0, true)
      @lines
    end

    def self.check(name, got, want)
      @lines << (got == want ? "skills ok: #{name}" :
                 "SKILLS FAIL: #{name}: got #{got.inspect}, want #{want.inspect}")
    end
  end
end
