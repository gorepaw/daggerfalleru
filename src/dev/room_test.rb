#==============================================================================
# ** Test room walkthrough (dev only)
#------------------------------------------------------------------------------
#  Used by autotest.rb when logs/autotest.flag says "room" (bash tools/roomtest.sh).
#  Starts in the "DEV: Test Room" map (tools/data/make_test_room.rb) and runs
#  the Phase 2 exit test by triggering its events in order, picking the listed
#  choices: join the Fighters Guild, take the rat contract, fight the nest,
#  collect the fee, drill, spar, wait 28 days, get promoted, open the journal,
#  walk out. Screenshots go to logs/room_*.png. Ends with ROOM PASS / ROOM FAIL.
#==============================================================================

module DF
  module RoomTest
    ROOM_NAME = "DEV: Test Room"
    QUEST = "test_rats"
    # [label, event id (nil = screenshot, :journal = open the journal), choices]
    STEPS = [
      [:look,     nil,      []],
      [:class,    9,        []],
      [:notice,   8,        []],
      [:clerk,    3,        []],
      [:join,     2,        [0]],
      [:accept,   3,        [0]],
      [:journal,  :journal, []],
      [:nest,     6,        []],
      [:collect,  3,        []],
      [:drill,    7,        [1]],
      [:spar,     7,        [0]],
      [:wait_28,  5,        [2]],
      [:rank,     2,        [0]],
      [:notice,   8,        []],
      [:clock,    4,        []],
      [:journal,  :journal, []],
      [:sheet,    :sheet,   []],
      [:exit,     1,        []],
    ]
    NEST_TRIES = 6

    def self.log(s); DF::AutoTest.log(s); end

    def self.room_id
      $data_mapinfos.keys.find { |k| $data_mapinfos[k].name == ROOM_NAME }
    end

    def self.begin
      id = room_id
      unless id
        log("ROOM FAIL: no map named #{ROOM_NAME} (run tools/data/make_test_room.rb)")
        return SceneManager.exit
      end
      $game_map.setup(id)
      $game_player.moveto(10, 3)
      $game_player.refresh
      $game_map.autoplay
      @i, @wait, @tries, @shots, @battles = 0, 40, 0, 0, 0
      @gold0, @day0 = $game_party.gold, DF.cal.day_count
      log("room: map #{id}, #{DF.cal.date_string} #{DF.cal.time_string}, gold #{@gold0}")
      SceneManager.goto(Scene_Map)
    end

    def self.next_choice
      (@choices && @choices.shift) || 0
    end

    def self.battle_started; @battles += 1; end

    def self.shot(name)
      @shots += 1
      path = "logs/room_#{@shots}_#{name}.png"
      DF::Shot.save(path)
      log("  screenshot #{path}")
    end

    def self.state
      a = $game_party.leader
      "#{DF.cal.date_string} #{DF.cal.time_string} | lv #{a.level} HP #{a.hp}/#{a.mhp} | gold #{$game_party.gold} | " \
        "FG rep #{DF.rep(41)} member #{DF.member?(41)} rank #{DF.guild_rank(41)} | " \
        "quest #{DF.quest_state(QUEST).inspect} stage #{DF.quest_stage(QUEST)} | Long Blade #{DF.skill('Long Blade')}"
    end

    def self.idle?
      !$game_map.interpreter.running? && !$game_message.busy? && !$game_player.transfer? &&
        !$game_map.any_event_starting? && SceneManager.scene_is?(Scene_Map)
    end

    # Called every Scene_Map frame.
    def self.update
      return if @done || @i.nil?
      if @wait > 0
        @wait -= 1
        return
      end
      return unless idle?
      if @current
        log("  after #{@current[0]}: #{state}")
        if @current[0] == :nest && DF.quest_stage(QUEST) < 1 && (@tries += 1) < NEST_TRIES
          log("  nest lost, retry #{@tries}")
          return start_step(@current)
        end
        @current = nil
      end
      step = STEPS[@i]
      return finish unless step
      @i += 1
      start_step(step)
    end

    def self.start_step(step)
      @current = step
      @choices = step[2].dup
      @wait = 10
      log("step #{step[0]}")
      case step[1]
      when nil      then shot("map")
      when :journal then SceneManager.call(Scene_DFJournal)
      when :sheet   then SceneManager.call(Scene_DFCharacter)
      else
        ev = $game_map.events[step[1]]
        return log("ROOM FAIL: event #{step[1]} missing") unless ev
        ev.start
      end
    end

    def self.finish
      @done = true
      checks = [
        ["picked Warrior", $game_party.leader.class.name == "Warrior"],
        ["joined the Fighters Guild", DF.member?(41)],
        ["promoted to rank 1+", DF.guild_rank(41) >= 1],
        ["contract completed", DF.quest_done?(QUEST)],
        ["fee paid", $game_party.gold >= @gold0 + 50],
        ["28+ days passed", DF.cal.day_count - @day0 >= 28],
        ["fought", @battles >= 2],
        ["walked out to the inn", $game_map.map_id == $data_system.start_map_id],
      ]
      checks.each { |name, ok| log(ok ? "room ok: #{name}" : "ROOM FAIL: #{name}") }
      log(checks.all? { |_, ok| ok } ? "ROOM PASS (#{@battles} battles)" : "ROOM FAIL")
      SceneManager.exit
    end
  end
end

if File.exist?("logs/autotest.flag") && (File.read("logs/autotest.flag").strip == "room" rescue false)
  class Scene_Map
    alias df_room_update update
    def update
      df_room_update
      DF::RoomTest.update if SceneManager.scene.equal?(self)
    end
  end

  # Choices are answered from the step's list instead of the keyboard.
  class Window_ChoiceList
    def start
      pick = DF::RoomTest.next_choice
      DF::AutoTest.log("  choice: #{$game_message.choices[pick]}")
      $game_message.choice_proc.call(pick)
    end
  end

  # Log every message box.
  class Window_Message
    alias df_room_process_all_text process_all_text
    def process_all_text
      DF::AutoTest.log("  msg: #{$game_message.all_text.gsub("\n", ' / ')}")
      df_room_process_all_text
    end
  end

  # Faster battles: no pauses between battle log lines.
  class Window_BattleLog
    def wait; @num_wait += 1; end   # wait_and_clear counts these
  end

  module BattleManager
    class << self
      alias df_room_battle_start battle_start
      def battle_start
        DF::RoomTest.battle_started
        DF::AutoTest.log("  battle: #{$game_troop.members.map { |e| e.name }.join(', ')}")
        df_room_battle_start
      end
    end
  end

  # The class pick shows the list, moves to Warrior, confirms.
  class Scene_DFClassPick
    alias df_room_update update
    def update
      df_room_update
      @df_t = (@df_t || 0) + 1
      case @df_t
      when 15 then DF::RoomTest.shot("class_pick")
      when 16
        i = @list.instance_variable_get(:@data).index { |_, n| n == "Warrior" }
        @list.select(i)
        @list.update_help
      when 25 then DF::RoomTest.shot("class_warrior"); on_list_ok
      when 40 then DF::RoomTest.shot("class_confirm"); on_confirm_yes
      end
    end
  end

  # The character sheet screenshots both pages, then closes.
  class Scene_DFCharacter
    alias df_room_update update
    def update
      df_room_update
      @df_t = (@df_t || 0) + 1
      DF::RoomTest.shot("sheet_attributes") if @df_t == 15
      @page.page += 1 if @df_t == 16
      DF::RoomTest.shot("sheet_skills") if @df_t == 30
      return_scene if @df_t == 31
    end
  end

  # The journal screenshots itself on both tabs, then closes.
  class Scene_DFJournal
    alias df_room_update update
    def update
      df_room_update
      @df_t = (@df_t || 0) + 1
      DF::RoomTest.shot("journal_active") if @df_t == 20
      next_tab if @df_t == 21
      DF::RoomTest.shot("journal_finished") if @df_t == 40
      return_scene if @df_t == 41
    end
  end
end
