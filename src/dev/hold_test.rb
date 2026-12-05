#==============================================================================
# ** Privateer's Hold walkthrough (dev only)
#------------------------------------------------------------------------------
#  Used by autotest.rb when logs/autotest.flag says "hold" (bash tools/holdtest.sh).
#  Starts a new game in the hold (tools/data/make_privateers_hold.rb), lets the
#  intro run (name, class pick: Warrior), then visits every event in route
#  order: it puts the player next to the event and starts it, as if walked up
#  to. The generator already checks that every event is reachable on foot.
#  In a fight it runs below 30% HP, then drinks potions and tries again; a
#  lost fight is retried too. Ends with HOLD PASS / HOLD FAIL.
#  Screenshots go to logs/hold_*.png.
#==============================================================================

module DF
  module HoldTest
    MAP_NAME  = "Privateer's Hold"
    TOWN_NAME = "Gothway Garden"
    QUEST     = "ph_escape"
    KEY_NAME  = "Captain's Key"
    # [label, event name (:shot = screenshot here), choices]
    STEPS = [
      [:cove,       :shot,                         []],
      [:sea_chest,  "PH: Sea chest (weapon)",      []],
      [:sailor,     "PH: Drowned sailor (clue)",   []],
      [:grotto,     "PH: Grotto chest",            []],
      [:rat_1,      "PH: Rat (cove path)",         []],
      [:rat_2,      "PH: Rat (tunnel)",            []],
      [:stone,      "PH: Loose stone",             []],
      [:gate_shut,  "PH: Gate",                    []],
      [:bat_1,      "PH: Giant Bat (hub)",         []],
      [:hub,        :shot,                         []],
      [:bat_2,      "PH: Giant Bat (stores)",      []],
      [:stores,     "PH: Stores chest",            []],
      [:imp,        "PH: Imp (bunkroom guard)",    []],
      [:desk,       "PH: Captain's desk (key)",    []],
      [:footlocker, "PH: Footlocker (armor)",      []],
      [:bed,        "PH: Bed (rest)",              [0]],
      [:bunkroom,   :shot,                         []],
      [:gate_open,  "PH: Gate",                    []],
      [:hall,       :shot,                         []],
      [:exit,       "PH: Exit stairs",             [0]],
      [:town,       :shot,                         []],
    ]
    FIGHT_TRIES = 6
    FLEE_HP     = 0.3     # run from a fight below this share of max HP
    HEAL_HP     = 0.7     # drink potions before a retry until this share
    DIRS = [[0, 1, 8], [-1, 0, 6], [1, 0, 4], [0, -1, 2]]   # neighbour offset, direction to face the event

    def self.log(s); DF::AutoTest.log(s); end
    def self.map_id(name); $data_mapinfos.keys.find { |k| $data_mapinfos[k].name == name }; end

    def self.begin
      id = map_id(MAP_NAME)
      unless id && $game_map.map_id == id
        log("HOLD FAIL: new game doesn't start in #{MAP_NAME} (run tools/data/make_privateers_hold.rb)")
        return SceneManager.exit
      end
      @i, @wait, @tries, @shots, @battles, @wins, @fled = 0, 30, 0, 0, 0, 0, 0
      @gold0 = $game_party.gold
      log("hold: map #{id} start (#{$game_player.x},#{$game_player.y}), #{DF.cal.date_string} #{DF.cal.time_string}")
      SceneManager.goto(Scene_Map)
    end

    def self.next_choice; (@choices && @choices.shift) || 0; end
    def self.battle_started; @battles += 1; end

    def self.battle_ended(result)
      @wins += 1 if result == 0
      @fled += 1 if result == 1
      log("  battle end: #{%w(win escape lose)[result]} after #{$game_troop.turn_count} turns")
    end

    # Asked at the start of each battle turn (walk_test.rb).
    def self.flee?
      a = $game_party.leader
      a.hp < a.mhp * FLEE_HP
    end

    # Drinks potions until HP is back up (or none are left).
    def self.heal_up
      a = $game_party.leader
      potion = $data_items.compact.find { |i| i.name == "Potion of Minor Health" }
      while potion && a.hp < a.mhp * HEAL_HP && $game_party.has_item?(potion)
        $game_party.consume_item(potion)
        a.item_apply(a, potion)
        log("  drank a potion: HP #{a.hp}/#{a.mhp}")
      end
    end

    def self.shot(name)
      @shots += 1
      path = "logs/hold_#{@shots}_#{name}.png"
      DF::Shot.save(path)
      log("  screenshot #{path}")
    end

    def self.state
      a = $game_party.leader
      gear = a.equips.compact.map { |e| e.name }.join(", ")
      "map #{$game_map.map_id} (#{$game_player.x},#{$game_player.y}) | #{DF.cal.time_string} | #{a.name} #{a.class.name} lv #{a.level} " \
        "HP #{a.hp}/#{a.mhp} | gold #{$game_party.gold} | gear: #{gear}"
    end

    def self.idle?
      !$game_map.interpreter.running? && !$game_message.busy? && !$game_player.transfer? &&
        !$game_map.any_event_starting? && SceneManager.scene_is?(Scene_Map)
    end

    def self.rpg(ev); ev.instance_variable_get(:@event); end
    def self.event(name); $game_map.events.values.find { |e| rpg(e).name == name }; end
    def self.cleared?(name)
      ev = event(name)
      ev && $game_self_switches[[$game_map.map_id, ev.id, "A"]]
    end
    def self.fight?(name)
      ev = event(name)
      ev && rpg(ev).pages[0].trigger == 2
    end

    # Called every Scene_Map frame.
    def self.update
      return if @done || @i.nil?
      return @wait -= 1 if @wait > 0
      return unless idle?
      return unless DF.quest_active?(QUEST) || DF.quest_done?(QUEST)   # intro still running
      if @current
        log("  after #{@current[0]}: #{state}")
        name = @current[1]
        if name.is_a?(String) && fight?(name) && !cleared?(name) && $game_map.map_id == map_id(MAP_NAME)
          if (@tries += 1) >= FIGHT_TRIES
            log("HOLD FAIL: #{name} not beaten in #{FIGHT_TRIES} tries")
            return finish
          end
          log("  not beaten, retry #{@tries}")
          heal_up
          return start_step(@current)
        end
        @tries = 0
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
      return shot(step[0].to_s) if step[1] == :shot
      ev = event(step[1])
      return log("HOLD FAIL: no event #{step[1]}") unless ev
      approach(ev)
      ev.start
    end

    # Stands the player on a free tile next to the event, facing it.
    def self.approach(ev)
      DIRS.each do |dx, dy, face|
        x, y = ev.x + dx, ev.y + dy
        next unless $game_map.valid?(x, y) && $game_map.passable?(x, y, face)
        next if $game_map.events_xy_nt(x, y).any? { |e| e.normal_priority? }
        $game_player.moveto(x, y)
        $game_player.set_direction(face)
        return
      end
      log("  no free tile next to #{rpg(ev).name}, starting it from (#{$game_player.x},#{$game_player.y})")
    end

    def self.finish
      @done = true
      a = $game_party.leader
      key = $data_items.compact.find { |i| i.name == KEY_NAME }
      gate = event("PH: Gate")
      checks = [
        ["picked Warrior", a.class.name == "Warrior"],
        ["armed from the sea chest", !a.weapons.empty?],
        ["armor from the footlocker", !a.armors.empty?],
        ["beat all 5 enemies", @wins >= 5],
        ["key used up", key && !$game_party.has_item?(key)],
        ["found 80+ gold", $game_party.gold >= @gold0 + 80],
        ["quest complete", DF.quest_done?(QUEST)],
        ["walked out to #{TOWN_NAME}", $game_map.map_id == map_id(TOWN_NAME)],
      ]
      checks.each { |name, ok| log(ok ? "hold ok: #{name}" : "HOLD FAIL: #{name}") }
      log(checks.all? { |_, ok| ok } ? "HOLD PASS (#{@battles} battles, #{@wins} won, #{@fled} fled)" : "HOLD FAIL")
      SceneManager.exit
    end
  end
end
