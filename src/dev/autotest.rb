#==============================================================================
# ** Auto battle test (dev only)
#------------------------------------------------------------------------------
#  Does nothing unless the file logs/autotest.flag exists. When it does:
#  skips the title, starts a new game, fights troop TROOP_ID with the party
#  on auto-battle, writes the outcome to logs/autotest.log, and quits.
#
#  Run:  create logs/autotest.flag, then launch "Game.exe test"
#==============================================================================

module DF
  module AutoTest
    FLAG     = "logs/autotest.flag"
    LOG      = "logs/autotest.log"
    # Troop to fight: the flag file's first line if it's a number, else 1.
    TROOP_ID = (File.read(FLAG).to_i rescue 0).nonzero? || 1
    # "room", "hold" or "town" in the flag file runs a walkthrough instead (walk_test.rb).

    def self.enabled?; File.exist?(FLAG); end

    def self.log(line)
      File.open(LOG, "a") { |f| f.puts("[#{Time.now.strftime('%H:%M:%S')}] #{line}") }
    end

    def self.finish(result)
      return if @finished
      @finished = true
      DF::SkillsTest.after_battle.each { |l| log(l) } if defined?(DF::SkillsTest)
      log("RESULT: #{result} after #{$game_troop.turn_count} turns")
      $game_party.members.each { |a| log("  #{a.name}: HP #{a.hp}/#{a.mhp}") }
      SceneManager.exit
    end
  end
end

if DF::AutoTest.enabled?
  File.open(DF::AutoTest::LOG, "w") { |f| f.puts("Daggerfalleru auto battle test") }

  # Silent test runs: no music, sound effects or jingles.
  module Audio
    class << self
      [:bgm_play, :bgs_play, :me_play, :se_play].each do |m|
        define_method(m) { |*args| }
      end
    end
  end

  # Watchdog: if frames stop advancing, say whether the game is stuck inside
  # Graphics.update (window lost focus, RGSS pauses) or in Ruby code (a hang).
  module Graphics
    class << self
      attr_accessor :df_frames, :df_in_update
      alias df_autotest_update update
      def update
        @df_in_update = true
        df_autotest_update
        @df_in_update = false
        @df_frames = (@df_frames || 0) + 1
      end
    end
  end
  Thread.new do
    last = -1
    loop do
      sleep 10
      f = Graphics.df_frames || 0
      if f == last
        where = Graphics.df_in_update ? "inside Graphics.update (window unfocused?)" : "in Ruby code (hang?)"
        DF::AutoTest.log("WATCHDOG: no frames for 10s, stuck #{where}")
      end
      last = f
    end
  end

  # Replaces the title screen as the first scene.
  class Scene_AutoTest < Scene_Base
    def start
      super
      DataManager.setup_new_game
      return DF::Walk.test.begin if DF::Walk.active?   # room / hold / town walkthroughs
      if defined?(DF::CalendarTest)
        DF::CalendarTest.run[1].each { |l| DF::AutoTest.log(l) }
      end
      DF::SkillsTest.run.each { |l| DF::AutoTest.log(l) } if defined?(DF::SkillsTest)
      DF::CombatTest.run.each { |l| DF::AutoTest.log(l) } if defined?(DF::CombatTest)
      DF::PartyTest.run.each { |l| DF::AutoTest.log(l) } if defined?(DF::PartyTest)
      DF::FactionTest.run.each { |l| DF::AutoTest.log(l) } if defined?(DF::FactionTest)
      DF::QuestTest.run.each { |l| DF::AutoTest.log(l) } if defined?(DF::QuestTest)
      DF::QGenTest.run.each { |l| DF::AutoTest.log(l) } if defined?(DF::QGenTest)
      DF::CompanionsTest.run.each { |l| DF::AutoTest.log(l) } if defined?(DF::CompanionsTest)
      DF::TopicsTest.run.each { |l| DF::AutoTest.log(l) } if defined?(DF::TopicsTest)
      DF::CrimeTest.run.each { |l| DF::AutoTest.log(l) } if defined?(DF::CrimeTest)
      DF::ItemsTest.run.each { |l| DF::AutoTest.log(l) } if defined?(DF::ItemsTest)
      DF::EconomyTest.run.each { |l| DF::AutoTest.log(l) } if defined?(DF::EconomyTest)
      DF::MainQuestTest.run.each { |l| DF::AutoTest.log(l) } if defined?(DF::MainQuestTest)
      DF::CharacterTest.run.each { |l| DF::AutoTest.log(l) } if defined?(DF::CharacterTest)
      names = $game_party.members.map { |a| a.name }
      DF::AutoTest.log("party: #{names.inspect}")
      DF::AutoTest.log("troop #{DF::AutoTest::TROOP_ID}: #{$data_troops[DF::AutoTest::TROOP_ID].name}")
      BattleManager.setup(DF::AutoTest::TROOP_ID, true, true)
      SceneManager.snapshot_for_background   # battle backdrop blurs the map snapshot
      SceneManager.goto(Scene_Battle)
    end
  end

  module SceneManager
    def self.first_scene_class; Scene_AutoTest; end
  end

  class Game_Actor
    def auto_battle?; true; end
  end

  class Window_Message
    def input_pause; wait(10); end   # no button presses needed
  end

  module BattleManager
    class << self
      unless DF::Walk.active?
      def process_victory; DF::AutoTest.finish(:victory); true; end
      def process_defeat;  DF::AutoTest.finish(:defeat);  true; end
      def process_abort;   DF::AutoTest.finish(:abort);   true; end
      end

      alias df_autotest_turn_start turn_start
      def turn_start
        DF::AutoTest.log("turn #{$game_troop.turn_count + 1} start")
        df_autotest_turn_start
      end

      alias df_autotest_turn_end turn_end
      def turn_end
        df_autotest_turn_end
        hp = ($game_party.members + $game_troop.members).map { |b| "#{b.name} #{b.hp}/#{b.mhp}" }
        DF::AutoTest.log("turn end: #{hp.join(', ')}")
      end
    end
  end

  class Scene_Battle
    alias df_autotest_update_basic update_basic
    def update_basic
      df_autotest_update_basic
      @df_frames = (@df_frames || 0) + 1
      if @df_frames % 300 == 0
        DF::AutoTest.log("frame #{@df_frames}: phase=#{BattleManager.instance_variable_get(:@phase).inspect} " \
          "subject=#{@subject && @subject.name} msg_busy=#{$game_message.busy?}")
      end
    end
  end
end
