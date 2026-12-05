#==============================================================================
# ** Calendar  (Daggerfalleru)
#------------------------------------------------------------------------------
#  Game clock: 60 min/hour, 24 h/day, 30 days/month, 12 months/year,
#  7-day week. Month and weekday names come from FALL.EXE's string table.
#
#  How time passes
#  - Overworld maps (note tag <overworld>, or ids in OVERWORLD_MAPS): each step
#    costs Daggerfall's fast-travel time for the climate under the player,
#    scaled to how many world-map pixels one tile covers (1000 / map width;
#    a 320x160 map gives 3.125, the same ratio as the original travel map).
#    Daggerfall's formula, per world-map pixel:
#      land:  ((102 * transport >> 8) * (512 - terrain_mod)) >> 8
#             transport: foot 256, cart 192, horse 128
#             terrain_mod: desert 240, mountain 220, rainforest/swamp 200,
#                          subtropical 230, woods 250
#      ocean: ship 51, otherwise 255
#      camping out (not inns): * 300 >> 8      reckless: total / 2
#    Default (cautious, camping, on foot) is 378–453 min per tile (6.3–7.6 h).
#  - Other maps: the clock runs at Daggerfall's 12x time scale while the
#    player can move (1 game minute per 5 real seconds). Paused during
#    events, messages, menus and battles. Note tag <timeless> turns it off.
#  - Script calls: DF.cal.advance(min), DF.cal.advance_hours(h),
#    DF.cal.rest_until(hour).
#
#  Day/night: maps tagged <outdoor> (and overworld maps) get a screen tone
#  that follows the hour. Switch DF::IDS::SW_CLOCK_PAUSED stops the clock.
#
#  Events read the clock from variables 1–7 (a mirror, don't write to them)
#  and switch 2 (night). Message codes: \DATE  \TIME  \YEAR  \WEEKDAY  \MONTH
#  Conditional branch script: DF.cal.open?(9, 17)  or  DF.cal.shop_open?(:bank)
#==============================================================================

module DF
  module IDS
    # Switches (1–20: system & debug)
    SW_CLOCK_PAUSED = 1
    SW_NIGHT        = 2
    # Variables (1–20: calendar). Mirrors of DF.cal, refreshed on every change.
    VAR_MINUTE    = 1
    VAR_HOUR      = 2
    VAR_DAY       = 3   # 1–30
    VAR_MONTH     = 4   # 1–12
    VAR_YEAR      = 5
    VAR_WEEKDAY   = 6   # 0–6, index into CalendarConfig::WEEKDAYS
    VAR_DAY_COUNT = 7   # days since the game started (for deadlines)
  end

  module CalendarConfig
    MONTHS = ["Morning Star", "Sun's Dawn", "First Seed", "Rain's Hand",
              "Second Seed", "Mid Year", "Sun's Height", "Last Seed",
              "Hearthfire", "Frostfall", "Sun's Dusk", "Evening Star"]
    WEEKDAYS = ["Morndas", "Tirdas", "Middas", "Turdas", "Fredas",
                "Loredas", "Sundas"]
    DAYS_PER_MONTH  = 30
    MINUTES_PER_DAY = 24 * 60
    DAYS_PER_YEAR   = DAYS_PER_MONTH * 12

    # New-game date and time. WEEKDAY_OFFSET picks which weekday absolute
    # day 0 (1st of month 1, year 0) falls on.
    START_YEAR, START_MONTH, START_DAY = 405, 1, 1
    START_HOUR, START_MINUTE = 12, 0
    WEEKDAY_OFFSET = 0

    # Maps that count as overworld even without the <overworld> note tag.
    OVERWORLD_MAPS = [7]   # Map007 "WorldMap2"

    # Local-map clock: real frames per game minute. 300 = 12x real time at 60 fps.
    FRAMES_PER_MINUTE = 300

    # Daggerfall world grid size, used to scale overworld steps.
    WORLD_W, WORLD_H = 1000, 500
    CLIMATE_FILE    = "Data/WorldClimate.rvdata2"   # tools/bake_climate.py
    CLIMATE_SIZE    = [320, 160]
    DEFAULT_CLIMATE = 231                           # woodlands

    DAWN_HOUR, DUSK_HOUR = 6, 18                    # SW_NIGHT outside these

    # Opening hours [open, close) for DF.cal.shop_open?(key). close < open wraps
    # past midnight; [0, 24] means always open. Placeholder values: tune freely.
    SHOP_HOURS = {
      :default => [6, 18],
      :tavern  => [0, 24],
      :temple  => [0, 24],
      :guild   => [11, 23],
      :bank    => [8, 15],
    }

    # Screen tone keyframes [hour, red, green, blue, gray] for outdoor maps.
    TONES = [
      [0,  -68, -68,   0, 68],
      [4,  -68, -68,   0, 68],
      [6,  -20, -34, -34, 17],
      [8,    0,   0,   0,  0],
      [17,   0,   0,   0,  0],
      [19,  17, -26, -51, 17],
      [21, -68, -68,   0, 68],
      [24, -68, -68,   0, 68],
    ]
  end

  # Daggerfall's fast-travel cost per world-map pixel.
  module Travel
    OCEAN = 223
    # climate code (223..232) -> terrain modifier index
    CLIMATE_INDEX = [0, 0, 0, 1, 2, 3, 4, 5, 5, 5]
    TERRAIN_MOD   = [240, 220, 200, 200, 230, 250]
    TRANSPORT     = { :foot => 256, :cart => 192, :horse => 128 }

    def self.minutes_per_pixel(climate, transport, ship, inn)
      if climate == OCEAN || ship
        m = ship ? 51 : 255
      else
        idx = CLIMATE_INDEX[climate - OCEAN] || 5
        t = TRANSPORT[transport] || 256
        m = (((102 * t) >> 8) * (512 - TERRAIN_MOD[idx])) >> 8
      end
      m = (300 * m) >> 8 unless inn
      m
    end

    def self.climate_table
      return @table if @table_loaded
      @table_loaded = true
      @table = load_data(CalendarConfig::CLIMATE_FILE) rescue nil
    end

    # Climate code for tile (x, y) of a map of size w x h.
    def self.climate_at(x, y, w, h)
      tbl = climate_table
      return CalendarConfig::DEFAULT_CLIMATE unless tbl
      tw, th = CalendarConfig::CLIMATE_SIZE
      cx = [[x * tw / w, 0].max, tw - 1].min
      cy = [[y * th / h, 0].max, th - 1].min
      tbl.getbyte(cy * tw + cx) || CalendarConfig::DEFAULT_CLIMATE
    end
  end

  class Calendar
    include CalendarConfig

    attr_reader   :total   # minutes since 00:00, 1st of month 1, year 0
    attr_accessor :speed, :sleep, :transport   # :cautious/:reckless, :camp/:inn, :foot/:cart/:horse

    def initialize
      @total = date_to_minutes(START_YEAR, START_MONTH, START_DAY, START_HOUR, START_MINUTE)
      @start_day = @total / MINUTES_PER_DAY
      @speed, @sleep, @transport = :cautious, :camp, :foot
      @step_carry = 0.0
      @frame_carry = 0
    end

    def date_to_minutes(year, month, day, hour = 0, minute = 0)
      days = year * DAYS_PER_YEAR + (month - 1) * DAYS_PER_MONTH + (day - 1)
      days * MINUTES_PER_DAY + hour * 60 + minute
    end

    def minute;      @total % 60;                         end
    def hour;        (@total / 60) % 24;                  end
    def abs_day;     @total / MINUTES_PER_DAY;            end
    def day;         abs_day % DAYS_PER_MONTH + 1;        end
    def month;       (abs_day / DAYS_PER_MONTH) % 12 + 1; end
    def year;        abs_day / DAYS_PER_YEAR;             end
    def weekday;     (abs_day + WEEKDAY_OFFSET) % 7;      end
    def day_count;   abs_day - @start_day;                end
    def month_name;  MONTHS[month - 1];                   end
    def weekday_name; WEEKDAYS[weekday];                  end
    def hour_f;      hour + minute / 60.0;                end
    def night?;      hour < DAWN_HOUR || hour >= DUSK_HOUR; end

    def self.ordinal(n)
      return "#{n}th" if (11..13).include?(n % 100)
      "#{n}" + (["th", "st", "nd", "rd"][n % 10] || "th")
    end

    # Same layout as FALL.EXE: "%s the %d%s of %s"
    def date_string; "#{weekday_name} the #{Calendar.ordinal(day)} of #{month_name}"; end

    # Date string for any minute total (journal entries, deadlines).
    def self.date_at(total)
      d = total / MINUTES_PER_DAY
      "#{WEEKDAYS[(d + WEEKDAY_OFFSET) % 7]} the #{ordinal(d % DAYS_PER_MONTH + 1)} " \
        "of #{MONTHS[(d / DAYS_PER_MONTH) % 12]}"
    end
    def time_string; format("%d:%02d", hour, minute); end

    #--- changing time --------------------------------------------------------
    def advance(minutes)
      minutes = minutes.to_i
      return if minutes <= 0
      @total += minutes
      sync
    end

    def advance_hours(h); advance((h * 60).round); end

    # Advance to the next time the clock reads hour:minute (rest, wait, sleep).
    def rest_until(h, m = 0)
      target = h * 60 + m
      now = @total % MINUTES_PER_DAY
      wait = (target - now) % MINUTES_PER_DAY
      wait = MINUTES_PER_DAY if wait == 0
      advance(wait)
    end

    def paused?; $game_switches && $game_switches[IDS::SW_CLOCK_PAUSED]; end

    # Minutes one overworld step costs at tile (x, y) of the current map.
    def step_minutes(x, y, ship = false)
      w, h = $game_map.width, $game_map.height
      climate = Travel.climate_at(x, y, w, h)
      per_px = Travel.minutes_per_pixel(climate, @transport, ship, @sleep == :inn)
      m = per_px * (WORLD_W.to_f / w)
      m /= 2.0 if @speed == :reckless
      m
    end

    def on_overworld_step
      return if paused?
      pl = $game_player
      @step_carry += step_minutes(pl.x, pl.y, !pl.vehicle.nil?)   # any vehicle = ship rate
      whole = @step_carry.floor
      @step_carry -= whole
      advance(whole)
      update_tone(20)
    end

    # Called once per Scene_Map frame on non-overworld maps.
    def update_local_clock
      return if paused? || $game_map.df_timeless? || $game_map.df_overworld?
      return if $game_map.interpreter.running? || $game_message.busy?
      @frame_carry += 1
      return if @frame_carry < FRAMES_PER_MINUTE
      @frame_carry = 0
      advance(1)
      update_tone(0)
    end

    #--- shop hours -----------------------------------------------------------
    def open?(open_h, close_h)
      return true if close_h - open_h >= 24
      h = hour
      open_h <= close_h ? (h >= open_h && h < close_h) : (h >= open_h || h < close_h)
    end

    def shop_open?(key = :default)
      o, c = SHOP_HOURS[key] || SHOP_HOURS[:default]
      open?(o, c)
    end

    #--- mirrors ---------------------------------------------------------------
    def sync
      return unless $game_variables && $game_switches && $game_system
      return unless $game_system.df_calendar.equal?(self)   # only the live clock
      $game_variables[IDS::VAR_MINUTE]    = minute
      $game_variables[IDS::VAR_HOUR]      = hour
      $game_variables[IDS::VAR_DAY]       = day
      $game_variables[IDS::VAR_MONTH]     = month
      $game_variables[IDS::VAR_YEAR]      = year
      $game_variables[IDS::VAR_WEEKDAY]   = weekday
      $game_variables[IDS::VAR_DAY_COUNT] = day_count
      $game_switches[IDS::SW_NIGHT]       = night?
    end

    def tone_now
      hf = hour_f
      i = 0
      i += 1 while i < TONES.size - 2 && hf >= TONES[i + 1][0]
      a, b = TONES[i], TONES[i + 1]
      t = (hf - a[0]) / (b[0] - a[0]).to_f
      v = (1..4).map { |i| a[i] + (b[i] - a[i]) * t }
      Tone.new(*v)
    end

    # Applies the hour's tone on outdoor maps, or clears ours indoors.
    def update_tone(duration = 0)
      return unless $game_map && $game_map.screen
      if $game_map.df_outdoor?
        $game_map.screen.start_tone_change(tone_now, duration)
        @tinted = true
      elsif @tinted
        $game_map.screen.start_tone_change(Tone.new(0, 0, 0, 0), 0)
        @tinted = false
      end
    end
  end

  def self.cal; $game_system.df_calendar; end
end

class Game_System
  def df_calendar; @df_calendar ||= DF::Calendar.new; end
end

class Game_Map
  alias df_cal_setup setup
  def setup(map_id)
    df_cal_setup(map_id)
    note = @map && @map.note ? @map.note : ""
    @df_overworld = !!(note =~ /<overworld>/i) ||
                    DF::CalendarConfig::OVERWORLD_MAPS.include?(map_id)
    @df_outdoor   = @df_overworld || !!(note =~ /<outdoor>/i)
    @df_timeless  = !!(note =~ /<timeless>/i)
    DF.cal.update_tone(0)
  end

  def df_overworld?; @df_overworld; end
  def df_outdoor?;   @df_outdoor;   end
  def df_timeless?;  @df_timeless;  end
end

class Game_Player
  alias df_cal_increase_steps increase_steps
  def increase_steps
    df_cal_increase_steps
    DF.cal.on_overworld_step if $game_map.df_overworld?
  end
end

class Scene_Map
  alias df_cal_update update
  def update
    df_cal_update
    DF.cal.update_local_clock if SceneManager.scene_is?(Scene_Map)
  end
end

module DataManager
  class << self
    alias df_cal_setup_new_game setup_new_game
    def setup_new_game
      df_cal_setup_new_game
      DF.cal.sync
    end

    alias df_cal_extract_save_contents extract_save_contents
    def extract_save_contents(contents)
      df_cal_extract_save_contents(contents)
      DF.cal.sync
    end
  end
end

class Window_Base
  alias df_cal_convert_escape_characters convert_escape_characters
  def convert_escape_characters(text)
    result = df_cal_convert_escape_characters(text)
    return result unless $game_system
    c = DF.cal
    result.gsub!(/\eDATE/i)    { c.date_string }
    result.gsub!(/\eTIME/i)    { c.time_string }
    result.gsub!(/\eYEAR/i)    { c.year.to_s }
    result.gsub!(/\eWEEKDAY/i) { c.weekday_name }
    result.gsub!(/\eMONTH/i)   { c.month_name }
    result
  end
end
