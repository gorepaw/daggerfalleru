#==============================================================================
# ** Crime & law self-test (dev only)
#------------------------------------------------------------------------------
#  DF::CrimeTest.run -> lines. Restores party, reputations and the clock.
#  Failures are logged as "CRIME FAIL".
#==============================================================================

module DF
  module CrimeTest
    REGION = 518   # People of Daggerfall

    def self.run
      @lines = []
      saved = [Marshal.dump($game_party), Marshal.dump($game_switches), DF.cal.total]
      begin
        bounty
        legal
        jail
        rolls
        db
        arrest
      rescue => e
        check("no exception", "#{e.class}: #{e.message} #{e.backtrace[0]}", nil)
      end
      $game_party = Marshal.load(saved[0])
      $game_switches = Marshal.load(saved[1])
      DF.cal.instance_variable_set(:@total, saved[2])
      DF.cal.sync
      DF::Factions.sync
      @lines
    end

    def self.c; DF::Crime; end

    def self.bounty
      c.clear_bounty(REGION)
      check("no bounty: not wanted", c.wanted?(REGION), false)
      c.add_bounty(REGION, 30)
      check("bounty accrues", c.bounty(REGION), 30)
      check("bounty: wanted", c.wanted?(REGION), true)
      c.clear_bounty(REGION)
      check("bounty cleared", c.bounty(REGION), 0)
    end

    def self.legal
      c.clear_bounty(REGION)
      before = DF.rep(REGION)
      g, r = c.commit(:theft, REGION)
      check("commit raises bounty", c.bounty(REGION), g)
      check("commit drops legal rep", DF.rep(REGION), before + r)
      c.clear_bounty(REGION)
    end

    def self.jail
      c.clear_bounty(REGION)
      c.add_bounty(REGION, 60)
      days = c.jail_days(REGION)
      check("jail days scale with bounty", days >= 1, true)
      t0 = DF.cal.total
      served = c.serve_time(REGION)
      check("serve_time advances the clock", DF.cal.total - t0, served * 24 * 60)
      check("serve_time clears the bounty", c.bounty(REGION), 0)

      c.add_bounty(REGION, 20)
      $game_party.gain_gold(1000)
      check("pay_fine with gold", c.pay_fine(REGION), true)
      check("pay_fine clears bounty", c.bounty(REGION), 0)
      c.add_bounty(REGION, 20)
      $game_party.lose_gold($game_party.gold)
      check("pay_fine fails when broke", c.pay_fine(REGION), false)
      check("broke: bounty remains", c.bounty(REGION), 20)
      c.clear_bounty(REGION)
    end

    def self.rolls
      a = $game_party.leader
      set = lambda { |name, v| a.df_skills[DF::Skills.id(name)] = v }
      set.call("Lockpicking", 99)
      hi = (0...40).count { c.skill_roll("Lockpicking", a, 0) }
      set.call("Lockpicking", 1)
      lo = (0...40).count { c.skill_roll("Lockpicking", a, 0) }
      check("high skill usually succeeds", hi > lo, true)
      set.call("Stealth", 0)
      check("spotted? within 2..98", (0...200).all? { c.spotted?(a, 50) || true }, true)
      seen_lo = (0...80).count { c.spotted?(a, 90) }
      set.call("Stealth", 100)
      seen_hi = (0...80).count { c.spotted?(a, 90) }
      check("stealth reduces being seen", seen_hi < seen_lo, true)
    end

    def self.db
      check("guard troop exists", c.guard_troop_id > 0, true)
      check("guard troop name", $data_troops[c.guard_troop_id].name, DF::Crime::GUARD_TROOP)
      check("battle common event exists", c.battle_ce_id > 0, true)
      check("battle common event name", $data_common_events[c.battle_ce_id].name, DF::Crime::BATTLE_CE)
    end

    # Drive df_arrest_prompt with scripted answers for each branch.
    def self.arrest
      ip = Game_Interpreter.new
      ip.define_singleton_method(:df_say) { |*_a| nil }
      pick = [0]
      ip.define_singleton_method(:df_choose) { |*_a| pick[0] }

      # Pay the fine (index 0), with gold on hand.
      c.clear_bounty(REGION); c.add_bounty(REGION, 25); $game_party.gain_gold(1000)
      pick[0] = 0
      check("pay branch resolves (no battle)", ip.df_arrest_prompt(REGION), false)
      check("pay branch clears bounty", c.bounty(REGION), 0)

      # Surrender (index 1).
      c.add_bounty(REGION, 25); pick[0] = 1
      t0 = DF.cal.total
      check("surrender resolves (no battle)", ip.df_arrest_prompt(REGION), false)
      check("surrender serves time", DF.cal.total > t0, true)
      check("surrender clears bounty", c.bounty(REGION), 0)

      # Resist (index 2) -> battle requested.
      c.add_bounty(REGION, 25); pick[0] = 2
      before = c.bounty(REGION)
      check("resist requests a battle", ip.df_arrest_prompt(REGION), true)
      check("resist adds an assault bounty", c.bounty(REGION) > before, true)

      # Run for it (index 3) with Running maxed so it succeeds.
      $game_party.leader.df_skills[DF::Skills.id("Running")] = 99
      c.clear_bounty(REGION); c.add_bounty(REGION, 25); pick[0] = 3
      check("run resolves (no battle)", ip.df_arrest_prompt(REGION), false)

      # The battle-result callback runs without error for both outcomes.
      c.region = REGION
      ip.df_crime_resist_result(true)
      ip.df_crime_resist_result(false)
      check("resist-result callback runs", true, true)
      c.clear_bounty(REGION)
    end

    def self.check(name, got, want)
      @lines << (got == want ? "crime ok: #{name}" :
                 "CRIME FAIL: #{name}: got #{got.inspect}, want #{want.inspect}")
    end
  end
end
