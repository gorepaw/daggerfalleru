#==============================================================================
# ** Overworld travel walkthrough (dev only)
#------------------------------------------------------------------------------
#  Flag "world" (bash tools/worldtest.sh). Proves the main-quest beats are
#  reachable by travelling the real overworld under the game's own rules: it
#  WALKS each landmass (its own BFS over Game_Map#passable?) and SAILS the Iliac
#  Bay by actually piloting the ship (board at the quay, steer over the water,
#  disembark on the far coast) -- no fast travel. The ship is gated behind the
#  Daggerfall court (stage :aubki_nulfaga), so the route advances the quest to
#  that point, then the harbour event berths the ship.
#
#  Route: walk Hold -> Gothway -> Daggerfall; sail to the Isle of Balfiera for
#  Direnni Tower; sail to Sentinel's landmass for Sentinel City and Underking's
#  Crypt; sail back and walk to Wayrest. Each location is entered and the
#  transfer checked. Random encounters are suppressed (combat is tools/autotest.sh).
#  Ends with WORLD PASS / WORLD FAIL.
#==============================================================================

module DF
  module WorldTest
    extend DF::RouteTest
    TAG     = "WORLD"
    OW_NAME = "WorldMap2"
    START   = [34, 51]
    MAXLEG  = 8000
    NEAR    = 2

    # [kind, arg, arg2]
    #   :enter  event name, destination map name  -- walk to it, enter, return
    #   :cross  [hub_x, hub_y]                     -- board, sail to that coast, land
    #   :do     proc                               -- run it (e.g. advance the quest)
    SCRIPT = [
      [:enter, "OW: Gothway Garden",    "Gothway Garden"],
      [:enter, "OW: Daggerfall City",   "Daggerfall City"],
      [:do,    proc { DF::MainQuest.advance(:aubki_nulfaga) }],
      [:cross, [229, 65]],   # Isle of Balfiera
      [:enter, "OW: Direnni Tower",     "Direnni Tower"],
      [:cross, [127, 109]],  # Sentinel's landmass
      [:enter, "OW: Sentinel City",     "Sentinel City"],
      [:enter, "OW: Underking's Crypt", "Underking's Crypt"],
      [:cross, [66, 68]],    # back to the continent
      [:enter, "OW: Wayrest City",      "Wayrest City"],
    ]

    DIRS4 = [[0, 1, 2], [0, -1, 8], [-1, 0, 4], [1, 0, 6]]

    def self.begin
      ow = map_id(OW_NAME)
      return (log("WORLD FAIL: no overworld map #{OW_NAME}"); SceneManager.exit) unless ow
      warrior = $data_classes.compact.find { |c| c.name == "Warrior" }
      DF::Character.apply_class($game_party.leader, warrior.id) if warrior
      skip_hold_intro
      @ow = ow
      $game_map.setup(ow)
      @solid = {}
      $game_map.events.each_value do |e|
        rpg = e.instance_variable_get(:@event)
        @solid[[e.x, e.y]] = true if rpg.pages.any? { |pg| pg.priority_type == 1 }
      end
      $game_player.moveto(START[0], START[1])
      $game_player.set_direction(8)
      $game_player.instance_variable_set(:@move_speed, 6)
      $game_player.define_singleton_method(:encounter) { false }
      $game_player.refresh
      @leg = 0; @results = []; @phase = :plan
      @legframes = 0; @tries = 0; @stuck = 0
      @shots = @battles = @wins = @fled = 0
      @done = false; @wait = 30
      log("world: start on #{OW_NAME} at #{START.inspect}")
      SceneManager.goto(Scene_Map)
    end

    def self.checks
      SCRIPT.select { |s| s[0] == :enter || s[0] == :cross }.map do |s|
        label = s[0] == :enter ? "enter #{s[2]}" : "sail to #{s[1].inspect}"
        r = @results.find { |l, _ok| l == label }
        [label, !!(r && r[1])]
      end
    end

    #--- terrain helpers -------------------------------------------------------
    def self.land?(x, y)
      $game_map.valid?(x, y) &&
        (2.step(8, 2).any? { |d| $game_map.passable?(x, y, d) })
    end
    def self.sea?(x, y)
      $game_map.valid?(x, y) && !land?(x, y) && $game_map.ship_passable?(x, y)
    end
    def self.dir_to(x, y, nx, ny)
      return 6 if nx > x
      return 4 if nx < x
      return 2 if ny > y
      return 8 if ny < y
      0
    end
    def self.can_walk?(x, y, dir, nx, ny)
      $game_map.valid?(nx, ny) &&
        $game_map.passable?(x, y, dir) && $game_map.passable?(nx, ny, 10 - dir)
    end

    # BFS over land (avoiding solid event tiles) to any tile satisfying goal?.
    def self.bfs(sx, sy, over, &goal)
      q = [[sx, sy]]; head = 0; prev = { [sx, sy] => nil }
      until head >= q.size
        x, y = q[head]; head += 1
        if goal.call(x, y) && !(x == sx && y == sy)
          out = []; cur = [x, y]
          while cur; out << cur; cur = prev[cur]; end
          out.reverse!; out.shift; return out
        end
        DIRS4.each do |dx, dy, dir|
          nx, ny = x + dx, y + dy
          next if prev.has_key?([nx, ny])
          if over == :land
            next if @solid[[nx, ny]]
            next unless can_walk?(x, y, dir, nx, ny)
          else # :sea
            next unless sea?(nx, ny)
          end
          prev[[nx, ny]] = [x, y]; q.push([nx, ny])
        end
      end
      nil
    end

    def self.walk_to_tile(gx, gy)
      return [] if $game_player.x == gx && $game_player.y == gy
      bfs($game_player.x, $game_player.y, :land) { |x, y| x == gx && y == gy }
    end
    def self.walk_to_adjacent(ex, ey)
      return [] if DIRS4.any? { |dx, dy, _| ex + dx == $game_player.x && ey + dy == $game_player.y }
      goal = {}; DIRS4.each { |dx, dy, _| goal[[ex + dx, ey + dy]] = true }
      bfs($game_player.x, $game_player.y, :land) { |x, y| goal[[x, y]] }
    end
    def self.sail_to_tile(gx, gy)
      return [] if $game_player.x == gx && $game_player.y == gy
      bfs($game_player.x, $game_player.y, :sea) { |x, y| x == gx && y == gy }
    end

    # a walkable land tile adjacent to (sx,sy) -- the quay for a ship there
    def self.land_neighbor(sx, sy)
      DIRS4.each { |dx, dy, _| return [sx + dx, sy + dy] if land?(sx + dx, sy + dy) && !@solid[[sx + dx, sy + dy]] }
      nil
    end
    # nearest [sea,land] pair to a hub: a sea tile the ship can reach that has a
    # walkable land neighbour to step onto.
    def self.landing_near(hx, hy, r = 14)
      best = nil; bd = 1 << 30
      (-r..r).each do |ox|
        (-r..r).each do |oy|
          x, y = hx + ox, hy + oy
          next unless sea?(x, y)
          ln = DIRS4.find { |dx, dy, _| land?(x + dx, y + dy) && !@solid[[x + dx, y + dy]] }
          next unless ln
          d = ox * ox + oy * oy
          (bd = d; best = [[x, y], [x + ln[0], y + ln[1]]]) if d < bd
        end
      end
      best
    end

    #--- frame loop ------------------------------------------------------------
    def self.boarded?; !$game_player.vehicle.nil?; end
    def self.transitioning?
      $game_player.instance_variable_get(:@vehicle_getting_on) ||
        $game_player.instance_variable_get(:@vehicle_getting_off)
    end
    def self.ready?
      !$game_message.busy? && !$game_player.transfer? &&
        !$game_player.moving? && !transitioning? && SceneManager.scene_is?(Scene_Map)
    end

    def self.update
      return if @done
      return (@wait -= 1) if @wait && @wait > 0
      return unless ready?
      @legframes += 1
      if @legframes > MAXLEG
        log("WORLD FAIL: step #{@leg} (#{(SCRIPT[@leg] || ['?']).inspect}) exceeded #{MAXLEG} frames")
        return finish
      end
      send("phase_#{@phase}")
    end

    def self.start_walk(path, after, label)
      unless path
        log("WORLD FAIL: #{label}: no path from [#{$game_player.x},#{$game_player.y}]")
        @results << [@curlabel, false] if @curlabel
        @leg += 1; @legframes = 0; @phase = :plan; return false
      end
      @path = path; @after = after; @stuck = 0; @phase = :walk
      log("  #{label}: #{path.size} tiles from [#{$game_player.x},#{$game_player.y}]")
      true
    end

    def self.phase_plan
      step = SCRIPT[@leg]
      return finish unless step
      @legframes = 0
      case step[0]
      when :do
        step[1].call; log("  step #{@leg}: do"); @leg += 1
      when :enter
        @curlabel = "enter #{step[2]}"
        @target = event(step[1]); @expect = step[2]
        unless @target
          log("WORLD FAIL: no event #{step[1]}"); @results << [@curlabel, false]; @leg += 1; return
        end
        start_walk(walk_to_adjacent(@target.x, @target.y), :trigger, "walk to #{step[1]}")
      when :cross
        @cross = step[1]; @curlabel = "sail to #{step[1].inspect}"
        ship = $game_map.ship
        if ship.nil? || ship.instance_variable_get(:@map_id) != @ow
          @tries += 1
          if @tries > 300
            log("WORLD FAIL: ship never berthed"); @results << [@curlabel, false]; @leg += 1
          end
          return
        end
        @tries = 0
        quay = land_neighbor(ship.x, ship.y)
        unless quay
          log("WORLD FAIL: no quay by ship [#{ship.x},#{ship.y}]"); @results << [@curlabel, false]; @leg += 1; return
        end
        @quay = quay
        start_walk(walk_to_tile(quay[0], quay[1]), :board, "walk to quay #{quay.inspect}")
      end
    end

    def self.phase_walk
      return if $game_player.moving?
      if @path.empty?
        @from = [$game_player.x, $game_player.y]
        @phase = @after; @tries = 0; return
      end
      nx, ny = @path.first
      $game_player.move_straight(dir_to($game_player.x, $game_player.y, nx, ny))
      if $game_player.x == nx && $game_player.y == ny
        @path.shift; @stuck = 0
      else
        @stuck += 1
        if @stuck > 20
          log("WORLD FAIL: stuck at [#{$game_player.x},#{$game_player.y}] (#{@curlabel})"); return finish
        end
      end
    end

    # --- entering a location ---
    def self.phase_trigger
      $game_player.set_direction(dir_to($game_player.x, $game_player.y, @target.x, @target.y))
      @choices = [0]; @tries = 0
      @target.start
      @phase = :confirm; @wait = 10
    end
    def self.phase_confirm
      want = map_id(@expect); got = $game_map.map_id
      if got == want
        log("  ENTER ok: #{@expect}"); @results << [@curlabel, true]; @phase = :return
      elsif got == @ow
        @tries += 1
        (log("WORLD FAIL: #{@expect} did not transfer"); @results << [@curlabel, false]; @phase = :return) if @tries > 90
      else
        log("WORLD FAIL: entered #{map_name}, wanted #{@expect}"); @results << [@curlabel, false]; @phase = :return
      end
    end
    def self.phase_return
      $game_player.reserve_transfer(@ow, @from[0], @from[1], 8)
      @leg += 1; @phase = :plan; @wait = 20
    end

    # --- sailing a crossing ---
    def self.phase_board
      ship = $game_map.ship
      $game_player.set_direction(dir_to($game_player.x, $game_player.y, ship.x, ship.y))
      $game_player.get_on_vehicle
      @phase = :board_wait; @wait = 5
    end
    def self.phase_board_wait
      return unless boarded?
      lp = landing_near(@cross[0], @cross[1])
      unless lp
        log("WORLD FAIL: no landing near #{@cross.inspect}"); @results << [@curlabel, false]
        @leg += 1; @phase = :plan; return
      end
      @land_sea, @land_land = lp
      start_walk(sail_to_tile(@land_sea[0], @land_sea[1]), :disembark, "sail to #{@land_sea.inspect}")
    end
    def self.phase_disembark
      $game_player.set_direction(dir_to($game_player.x, $game_player.y, @land_land[0], @land_land[1]))
      $game_player.get_off_vehicle
      @phase = :disembark_wait; @wait = 5
    end
    def self.phase_disembark_wait
      return if boarded? || $game_player.moving?
      dist = ($game_player.x - @cross[0]).abs + ($game_player.y - @cross[1]).abs
      log("  SAIL ok: landed at [#{$game_player.x},#{$game_player.y}] (#{dist} from hub)")
      @results << [@curlabel, true]
      @from = [$game_player.x, $game_player.y]
      @leg += 1; @phase = :plan; @wait = 10
    end
  end
end
