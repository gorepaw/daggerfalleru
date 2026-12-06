#==============================================================================
# ** Walkthrough test hooks (dev only)
#------------------------------------------------------------------------------
#  Shared by the scripted walkthroughs: room_test.rb (flag "room"),
#  hold_test.rb (flag "hold") and town_test.rb (flag "town"). Only active when logs/autotest.flag holds one of
#  those words. The active test module answers choices (next_choice), takes
#  screenshots (shot), counts battles, decides when to run (flee?, optional)
#  and runs each Scene_Map frame (update).
#==============================================================================

module DF
  module Walk
    MODES = { "room" => :RoomTest, "hold" => :HoldTest, "town" => :TownTest, "guild" => :GuildTest, "world" => :WorldTest }
    MODE = (File.read("logs/autotest.flag").strip rescue nil)
    def self.active?; !!MODES[MODE]; end
    def self.test; DF.const_get(MODES[MODE]); end
  end
end

if DF::Walk.active?
  class Scene_Map
    alias df_walk_update update
    def update
      df_walk_update
      DF::Walk.test.update if SceneManager.scene.equal?(self)
    end
  end

  # Choices are answered from the step's list instead of the keyboard.
  class Window_ChoiceList
    def start
      pick = DF::Walk.test.next_choice
      DF::AutoTest.log("  choice: #{$game_message.choices[pick]}")
      $game_message.choice_proc.call(pick)
    end
  end

  # Log every message box.
  class Window_Message
    alias df_walk_process_all_text process_all_text
    def process_all_text
      DF::AutoTest.log("  msg: #{$game_message.all_text.gsub("\n", ' / ')}")
      df_walk_process_all_text
    end
  end

  # Faster battles: no pauses between battle log lines.
  class Window_BattleLog
    def wait; @num_wait += 1; end   # wait_and_clear counts these
  end

  module BattleManager
    class << self
      alias df_walk_battle_start battle_start
      def battle_start
        DF::Walk.test.battle_started
        DF::AutoTest.log("  battle: #{$game_troop.members.map { |e| e.name }.join(', ')}")
        df_walk_battle_start
      end

      alias df_walk_battle_end battle_end
      def battle_end(result)
        DF::Walk.test.battle_ended(result)
        df_walk_battle_end(result)
      end
    end
  end

  # Running away: auto-battle never picks Escape, so ask the test (flee?) each turn.
  class Scene_Battle
    alias df_walk_start_party_command_selection start_party_command_selection
    def start_party_command_selection
      t = DF::Walk.test
      if !scene_changing? && BattleManager.can_escape? && t.respond_to?(:flee?) && t.flee?
        BattleManager.input_start          # input phase + fresh actions, as if the menu opened
        DF::AutoTest.log("  trying to flee")
        return command_escape              # failed escape: the enemies get a free turn
      end
      df_walk_start_party_command_selection
    end
  end

  # Name input keeps the default name.
  class Scene_Name
    alias df_walk_update update
    def update
      df_walk_update
      @df_t = (@df_t || 0) + 1
      DF::Walk.test.shot("name") if @df_t == 15
      on_input_ok if @df_t == 16
    end
  end

  # The class pick shows the list, moves to Warrior, confirms.
  class Scene_DFClassPick
    alias df_walk_update update
    def update
      df_walk_update
      @df_t = (@df_t || 0) + 1
      case @df_t
      when 15 then DF::Walk.test.shot("class_pick")
      when 16
        i = @list.instance_variable_get(:@data).index { |_, n| n == "Warrior" }
        @list.select(i)
        @list.update_help
      when 25 then DF::Walk.test.shot("class_warrior"); on_list_ok
      when 40 then DF::Walk.test.shot("class_confirm"); on_confirm_yes
      end
    end
  end

  # The character sheet screenshots both pages, then closes.
  class Scene_DFCharacter
    alias df_walk_update update
    def update
      df_walk_update
      @df_t = (@df_t || 0) + 1
      DF::Walk.test.shot("sheet_attributes") if @df_t == 15
      @page.page += 1 if @df_t == 16
      DF::Walk.test.shot("sheet_skills") if @df_t == 30
      return_scene if @df_t == 31
    end
  end

  # Shops screenshot themselves, then close.
  class Scene_Shop
    alias df_walk_update update
    def update
      df_walk_update
      @df_t = (@df_t || 0) + 1
      DF::Walk.test.shot("shop") if @df_t == 20
      return_scene if @df_t == 21
    end
  end

  # The journal screenshots itself on both tabs, then closes.
  class Scene_DFJournal
    alias df_walk_update update
    def update
      df_walk_update
      @df_t = (@df_t || 0) + 1
      DF::Walk.test.shot("journal_active") if @df_t == 20
      next_tab if @df_t == 21
      DF::Walk.test.shot("journal_finished") if @df_t == 40
      return_scene if @df_t == 41
    end
  end
end
