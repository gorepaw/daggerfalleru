#==============================================================================
# ** Companion self-test (dev only)
#------------------------------------------------------------------------------
#  DF::CompanionsTest.run -> lines. Checks the roster is sane, that the hire
#  board rotates and respects limits, that hiring and story joins work, then
#  puts the party, gold and switches back. Failures log as "COMPANION FAIL".
#  Needs the companion actors written (tools/data/make_companions.rb).
#==============================================================================

module DF
  module CompanionsTest
    def self.run
      @lines = []
      co = DF::Companions
      hl = co.hirelings
      return ["companion test skipped: empty roster"] if hl.empty?

      # --- registry sanity ---
      keys = hl.map { |e| e[:key] }
      check("unique hireling keys", keys.uniq.size, keys.size)
      aids = (hl + co.story).map { |e| e[:actor_id] }
      check("unique actor ids", aids.uniq.size, aids.size)
      check("one standing merc per city", co::CITIES_ORDER.count { |c| hl.any? { |e| e[:city] == c && e[:standing] } }, 4)
      missing = (hl + co.story).find { |e| !$data_actors[e[:actor_id]] || $data_actors[e[:actor_id]].name != e[:name] }
      if missing
        @lines << "COMPANION FAIL: actor #{missing[:actor_id]} (#{missing[:name]}) not written; run make_companions.rb"
        return @lines
      end
      sample = hl.first
      check("actor class matches roster", $data_actors[sample[:actor_id]].class_id, sample[:class_id])

      # --- board: size cap, determinism, per-city pools ---
      co::CITIES_ORDER.each do |city|
        b = co.board_available(city)
        check("board #{city} within cap", b.size <= DF::CompanionsConfig::SHOW_PER_CITY, true)
        check("board #{city} is stable", co.board_available(city).map { |e| e[:key] }, b.map { |e| e[:key] })
        check("board #{city} from that pool", b.all? { |e| e[:city] == city && !e[:standing] }, true)
      end

      # --- save state we touch ---
      gold0 = $game_party.gold
      mq0 = $game_switches[21]
      added = []
      $game_party.gain_gold(1000)

      # --- hire from a board ---
      city = co::CITIES_ORDER.find { |c| !co.board_available(c).empty? }
      if city
        e = co.board_available(city).first
        check("hire_entry ok", co.hire_entry(e), :ok)
        added << e[:actor_id]
        check("hired is in party", co.in_party?(e[:actor_id]), true)
        check("hired has a wage", DF.hired?(e[:actor_id]), true)
        check("hired drops off its board", co.board_available(e[:city]).any? { |x| x[:key] == e[:key] }, false)
      end

      # --- story gates ---
      none = co.story.find { |s| s[:gate] == :none }
      check("open story gate ready", co.story_ready?(none), true) if none
      mq = co.story.find { |s| s[:gate] == :mainquest }
      if mq
        $game_switches[21] = false
        check("mainquest gate shut when inactive", co.story_ready?(mq), false)
        $game_switches[21] = true
        check("mainquest gate open when active", co.story_ready?(mq), true)
      end

      # --- free story join ---
      if none
        check("story join is free", DF.join(none[:actor_id]), true)
        added << none[:actor_id]
        check("story companion in party", co.in_party?(none[:actor_id]), true)
        check("story companion has no wage", DF.hired?(none[:actor_id]), false)
      end

      # --- restore ---
      added.uniq.each { |id| DF.dismiss(id) }
      $game_switches[21] = mq0
      $game_party.lose_gold($game_party.gold)
      $game_party.gain_gold(gold0)
      $game_temp.df_popups = [] if $game_temp
      @lines
    end

    def self.check(name, got, want)
      @lines << (got == want ? "companion ok: #{name}" :
                 "COMPANION FAIL: #{name}: got #{got.inspect}, want #{want.inspect}")
    end
  end
end
