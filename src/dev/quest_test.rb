#==============================================================================
# ** Quest journal self-test (dev only)
#------------------------------------------------------------------------------
#  DF::QuestTest.run -> lines. Restores quests, reps and the clock.
#  Failures are logged as "QUEST FAIL".
#==============================================================================

module DF
  module QuestTest
    def self.run
      @lines = []
      saved = [Marshal.dump($game_party.df_quests), Marshal.dump($game_party.df_reps), DF.cal.total]
      day = 24 * 60

      check("date_at matches calendar", DF::Calendar.date_at(DF.cal.total), DF.cal.date_string)
      check("start", DF.quest_start("t_rats", "Rats in the Cellar", :giver => "Test Giver",
            :faction => "The Fighters Guild", :days => 3, :text => "Clear the cellar.",
            :done_rep => 5, :fail_rep => -4), true)
      check("no duplicate start", DF.quest_start("t_rats", "Again"), false)
      check("active", DF.quest_active?(:t_rats), true)
      check("faction resolved", DF::Quests.get("t_rats")[:faction], 41)
      check("3 days left", DF.quest_days_left("t_rats"), 3)
      DF.quest_note("t_rats", "They came from the sewer.")
      check("log entries", DF::Quests.get("t_rats")[:log].size, 2)
      check("stage starts 0", DF.quest_stage("t_rats"), 0)
      DF.quest_set_stage("t_rats", 2)
      check("stage set", DF.quest_stage("t_rats"), 2)

      DF.cal.advance(2 * day + 12 * 60)
      check("due today", DF.quest_days_left("t_rats"), 0)
      check("still active", DF.quest_active?("t_rats"), true)
      rep0 = DF.rep(41)
      DF.cal.advance(12 * 60)
      check("expired", DF.quest_failed?("t_rats"), true)
      check("fail rep applied", DF.rep(41), rep0 - 4)
      check("expiry logged", DF::Quests.get("t_rats")[:log].last[1], DF::QuestConfig::LOG_EXPIRED)
      check("can't finish a failed quest", DF.quest_done("t_rats"), false)

      DF.quest_start("t_free", "No Deadline", :faction => 41, :done_rep => 5)
      check("no deadline", DF.quest_days_left("t_free"), nil)
      DF.cal.advance(400 * day)
      check("no deadline never expires", DF.quest_active?("t_free"), true)
      rep0 = DF.rep(41)
      check("done", DF.quest_done("t_free", "Finished it."), true)
      check("done rep applied", DF.rep(41), rep0 + 5)
      check("tabs", [DF::Quests.list(0).size, DF::Quests.list(1).size], [0, 2])
      check("finished newest first", DF::Quests.list(1).map { |k, _| k }, ["t_free", "t_rats"])
      check("restart", DF.quest_start("t_rats", "Rats Again", :restart => true), true)
      check("restarted active", DF::Quests.list(0).map { |k, _| k }, ["t_rats"])

      if defined?(YEA::MENU)
        check("menu command", YEA::MENU::COMMANDS.include?(:df_journal), true)
      end
      check("menu handler", Scene_Menu.method_defined?(:command_df_journal), true)

      begin   # draw the journal once
        list = Window_DFQuestList.new(48)
        detail = Window_DFQuestDetail.new(list.width, 48)
        list.detail_window = detail
        [0, 1].each { |t| list.tab = t; list.update_help }
        detail.key = "t_free"
        list.dispose; detail.dispose
        check("journal windows draw", true, true)
      rescue => e
        check("journal windows draw", "#{e.class}: #{e.message}", true)
      end

      $game_party.instance_variable_set(:@df_quests, Marshal.load(saved[0]))
      $game_party.instance_variable_set(:@df_reps, Marshal.load(saved[1]))
      DF.cal.instance_variable_set(:@total, saved[2])
      DF.cal.sync
      DF::Factions.sync
      $game_temp.df_popups = []
      @lines
    end

    def self.check(name, got, want)
      @lines << (got == want ? "quest ok: #{name}" :
                 "QUEST FAIL: #{name}: got #{got.inspect}, want #{want.inspect}")
    end
  end
end
