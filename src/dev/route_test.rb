#==============================================================================
# ** Route walkthrough engine (dev only)
#------------------------------------------------------------------------------
#  Shared by hold_test.rb and town_test.rb. A test module extends DF::RouteTest
#  and defines STEPS, begin (set up, then start_route), checks (for finish),
#  and optionally ready? (wait before the first step). Steps:
#    [label, "Event name", [choices]]  stand next to that event on the current
#                                      map, facing it, and start it
#    [label, :shot]                    screenshot logs/<prefix>_N_<label>.png
#    [label, proc]                     call it (set time, remember something)
#  Fights (events with an event-touch page) are retried until beaten; in
#  battle it runs below FLEE_HP and drinks potions before the retry. A lost
#  fight that wakes you on another map (the temple) walks back first. Keyboard, battle and
#  scene hooks are in walk_test.rb.
#==============================================================================

module DF
  module RouteTest
    DIRS = [[0, 1, 8], [-1, 0, 6], [1, 0, 4], [0, -1, 2]]   # neighbour offset, direction to face the event
    FIGHT_TRIES = 6
    FLEE_HP     = 0.3     # run from a fight below this share of max HP
    HEAL_HP     = 0.7     # drink potions before a retry until this share

    def log(s); DF::AutoTest.log(s); end
    def map_id(name); $data_mapinfos.keys.find { |k| $data_mapinfos[k].name == name }; end
    def map_name; ($data_mapinfos[$game_map.map_id] || $data_mapinfos.values.first).name; end
    def tag; self::TAG; end

    def start_route
      @i, @wait, @tries, @shots, @battles, @wins, @fled = 0, 30, 0, 0, 0, 0, 0
      @visited = {}
      SceneManager.goto(Scene_Map)
    end

    def ready?; true; end
    def next_choice; (@choices && @choices.shift) || 0; end
    def battle_started; @battles += 1; end

    def battle_ended(result)
      @wins += 1 if result == 0
      @fled += 1 if result == 1
      log("  battle end: #{%w(win escape lose)[result]} after #{$game_troop.turn_count} turns")
    end

    # Asked at the start of each battle turn (walk_test.rb).
    def flee?
      a = $game_party.leader
      a.hp < a.mhp * FLEE_HP
    end

    # Drinks potions until HP is back up (or none are left).
    def heal_up
      a = $game_party.leader
      potion = $data_items.compact.find { |i| i.name == "Potion of Minor Health" }
      while potion && a.hp < a.mhp * HEAL_HP && $game_party.has_item?(potion)
        $game_party.consume_item(potion)
        a.item_apply(a, potion)
        log("  drank a potion: HP #{a.hp}/#{a.mhp}")
      end
    end

    def shot(name)
      @shots += 1
      path = "logs/#{tag.downcase}_#{@shots}_#{name}.png"
      DF::Shot.save(path)
      log("  screenshot #{path}")
    end

    def state
      a = $game_party.leader
      gear = a.equips.compact.map { |e| e.name }.join(", ")
      "#{map_name} (#{$game_player.x},#{$game_player.y}) | #{DF.cal.time_string} | #{a.name} #{a.class.name} lv #{a.level} " \
        "HP #{a.hp}/#{a.mhp} | gold #{$game_party.gold} | gear: #{gear}"
    end

    def idle?
      !$game_map.interpreter.running? && !$game_message.busy? && !$game_player.transfer? &&
        !$game_map.any_event_starting? && SceneManager.scene_is?(Scene_Map)
    end

    def rpg(ev); ev.instance_variable_get(:@event); end
    def event(name); $game_map.events.values.find { |e| rpg(e).name == name }; end
    def cleared?(name)
      ev = event(name)
      ev && $game_self_switches[[$game_map.map_id, ev.id, "A"]]
    end
    def fight?(name)
      ev = event(name)
      ev && rpg(ev).pages.any? { |pg| pg.trigger == 2 }
    end
    def step_cleared?; $game_self_switches[[@step_map, @step_ev, "A"]]; end
    def visited?(name); @visited[map_id(name)]; end

    # For tests that start past the hold: its intro (autorun) counts as seen.
    def skip_hold_intro
      hold = map_id("Privateer's Hold")
      intro = hold && load_data(sprintf("Data/Map%03d.rvdata2", hold)).events.values.find { |e| e.name == "PH: Intro" }
      $game_self_switches[[hold, intro.id, "A"]] = true if intro
    end

    # Called every Scene_Map frame.
    def update
      return if @done || @i.nil?
      return @wait -= 1 if @wait > 0
      return unless idle? && ready?
      @visited[$game_map.map_id] = true
      if @current
        log("  after #{@current[0]}: #{state}")
        name = @current[1]
        if name.is_a?(String) && @step_fight && !step_cleared?
          if $game_map.map_id != @step_map
            log("  back to map #{@step_map} for #{name}")
            $game_player.reserve_transfer(@step_map, @step_xy[0], @step_xy[1], 2)
            return @wait = 20
          end
          if (@tries += 1) >= FIGHT_TRIES
            log("#{tag} FAIL: #{name} not beaten in #{FIGHT_TRIES} tries")
            return finish
          end
          log("  not beaten, retry #{@tries}")
          heal_up
          return start_step(@current)
        end
        @tries = 0
        @current = nil
      end
      step = self::STEPS[@i]
      return finish unless step
      @i += 1
      start_step(step)
    end

    def start_step(step)
      @current = step
      @choices = (step[2] || []).dup
      @wait = 10
      log("step #{step[0]}")
      return shot(step[0].to_s) if step[1] == :shot
      return step[1].call if step[1].is_a?(Proc)
      ev = event(step[1])
      return log("#{tag} FAIL: no event #{step[1]} on #{map_name}") unless ev
      @step_map, @step_ev, @step_xy, @step_fight = $game_map.map_id, ev.id, [ev.x, ev.y], fight?(step[1])
      approach(ev)
      ev.start
    end

    # Stands the player on a free tile next to the event, facing it.
    def approach(ev)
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

    def finish
      @done = true
      checks.each { |name, ok| log(ok ? "#{tag.downcase} ok: #{name}" : "#{tag} FAIL: #{name}") }
      log(checks.all? { |_, ok| ok } ? "#{tag} PASS (#{@battles} battles, #{@wins} won, #{@fled} fled)" : "#{tag} FAIL")
      SceneManager.exit
    end
  end
end
