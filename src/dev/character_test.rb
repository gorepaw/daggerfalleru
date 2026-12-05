#==============================================================================
# ** Class pick / character sheet self-test (dev only)
#------------------------------------------------------------------------------
#  DF::CharacterTest.run -> lines. Uses a throwaway Game_Actor; draws every
#  class page and both sheet pages once. Failures: "CHARACTER FAIL".
#==============================================================================

module DF
  module CharacterTest
    def self.run
      @lines = []
      cc = DF::Character.career_classes
      check("18 career classes", cc.size, 18)
      mage = cc.find { |_, n| n == "Mage" }
      a = Game_Actor.new($game_party.leader.id)
      lv = a.level
      DF::Character.apply_class(a, mage[0])
      check("class changed", a.class_id, mage[0])
      check("career is Mage", a.df_career_name, "Mage")
      check("level kept", a.level, lv)
      lo, hi = DF::SkillConfig::START_PRIMARY
      check("primary skills rerolled in range", a.df_primary.all? { |i| a.df_skills[i].between?(lo, hi) }, true)
      check("healed", a.hp, a.mhp)
      k = DF::CAREERS["Mage"]
      want = [k[:attrs][0], k[:attrs][1], k[:attrs][2], k[:attrs][3], k[:attrs][4], k[:attrs][5], k[:attrs][6], k[:attrs][7]]
      check("attributes match the career at level 1", DF::Character.attributes(a), want) if a.level == 1
      into, per = DF::Character.level_progress(a)
      check("level progress at start", [into, per], [13, 15])

      begin
        list = Window_DFClassList.new(0, 200)
        info = Window_DFClassInfo.new(list.width, 0, 200)
        list.info_window = info
        cc.size.times { |i| list.select(i); list.update_help }
        list.dispose; info.dispose
        head = Window_DFCharHeader.new(a)
        page = Window_DFCharPage.new(head.height, a)
        page.page = 1
        page.page = 0
        head.dispose; page.dispose
        check("windows draw", true, true)
      rescue => e
        check("windows draw", "#{e.class}: #{e.message} #{e.backtrace[0]}", true)
      end
      if defined?(YEA::MENU)
        check("menu command", YEA::MENU::COMMANDS.include?(:df_character), true)
      end
      @lines
    end

    def self.check(name, got, want)
      @lines << (got == want ? "character ok: #{name}" :
                 "CHARACTER FAIL: #{name}: got #{got.inspect}, want #{want.inspect}")
    end
  end
end
