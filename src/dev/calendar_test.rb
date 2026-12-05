#==============================================================================
# ** Calendar self-test (dev only)
#------------------------------------------------------------------------------
#  DF::CalendarTest.run returns [ok?, lines]. Called by the auto battle test
#  after a new game is set up; any failure is logged as "CALENDAR FAIL".
#==============================================================================

module DF
  module CalendarTest
    def self.run
      @lines = []
      @ok = true
      t = DF::Travel
      # Daggerfall per-pixel minutes (cautious, camping unless noted)
      check("woods foot",       t.minutes_per_pixel(231, :foot, false, false), 121)
      check("desert foot",      t.minutes_per_pixel(224, :foot, false, false), 126)
      check("mountain foot",    t.minutes_per_pixel(226, :foot, false, false), 135)
      check("swamp foot",       t.minutes_per_pixel(228, :foot, false, false), 145)
      check("subtropical foot", t.minutes_per_pixel(229, :foot, false, false), 131)
      check("woods foot inn",   t.minutes_per_pixel(231, :foot, false, true),  104)
      check("woods horse",      t.minutes_per_pixel(231, :horse, false, false), 60)
      check("ocean ship",       t.minutes_per_pixel(223, :foot, true, false),   59)
      check("climate table",    !t.climate_table.nil?, true)
      check("climate 0,0 ocean", t.climate_at(0, 0, 320, 160), 223)

      c = DF::Calendar.new
      check("start date", c.date_string, "#{c.weekday_name} the 1st of Morning Star")
      check("start year", c.year, DF::CalendarConfig::START_YEAR)
      y = c.year
      c.advance(c.date_to_minutes(y + 1, 1, 1) - c.total - 1)
      check("last minute", [c.month_name, c.day, c.hour, c.minute], ["Evening Star", 30, 23, 59])
      w = c.weekday
      c.advance(1)
      check("new year", [c.year, c.month, c.day, c.hour], [y + 1, 1, 1, 0])
      check("weekday rolls", c.weekday, (w + 1) % 7)
      check("ordinals", [1, 2, 3, 4, 11, 12, 13, 21, 22, 30].map { |n| DF::Calendar.ordinal(n) },
            %w(1st 2nd 3rd 4th 11th 12th 13th 21st 22nd 30th))
      c.rest_until(12)
      check("rest_until", c.time_string, "12:00")
      check("open 9-17 at noon",  c.open?(9, 17), true)
      check("open 18-6 at noon",  c.open?(18, 6), false)
      check("night at noon",      c.night?, false)
      check("noon tone", tone_a(c.tone_now), [0, 0, 0, 0])
      c.rest_until(1)
      check("open 18-6 at 1:00",  c.open?(18, 6), true)
      check("night at 1:00",      c.night?, true)
      check("night tone", tone_a(c.tone_now), [-68, -68, 0, 68])

      g = DF.cal
      check("vars mirror", [$game_variables[1], $game_variables[2], $game_variables[5]],
            [g.minute, g.hour, g.year])
      overworld_step_test(g)
      [@ok, @lines]
    end

    # Steps once on the first overworld map, on a woodlands tile, then
    # returns to the start map.
    def self.overworld_step_test(g)
      id = DF::CalendarConfig::OVERWORLD_MAPS.first
      return unless id && File.exist?(sprintf("Data/Map%03d.rvdata2", id))
      $game_map.setup(id)
      w, h = $game_map.width, $game_map.height
      spot = nil
      (0...h).each do |y|
        (0...w).each do |x|
          if DF::Travel.climate_at(x, y, w, h) == 231
            spot = [x, y]; break
          end
        end
        break if spot
      end
      return check("overworld woodlands tile", spot.nil?, false) unless spot
      $game_player.moveto(*spot)
      before = g.total
      $game_player.increase_steps
      want = (121 * (1000.0 / w)).floor
      check("overworld step #{w}x#{h} at #{spot.inspect}", g.total - before, want)
      check("overworld tone", $game_map.df_outdoor?, true)
      $game_map.setup($data_system.start_map_id)
      $game_player.moveto($data_system.start_x, $data_system.start_y)
    end

    def self.tone_a(t); [t.red, t.green, t.blue, t.gray].map { |v| v.round }; end

    def self.check(name, got, want)
      if got == want
        @lines << "calendar ok: #{name}"
      else
        @ok = false
        @lines << "CALENDAR FAIL: #{name}: got #{got.inspect}, want #{want.inspect}"
      end
    end
  end
end
