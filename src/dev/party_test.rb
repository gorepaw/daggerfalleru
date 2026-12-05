#==============================================================================
# ** Party self-test (dev only)
#------------------------------------------------------------------------------
#  DF::PartyTest.run -> lines. Hires a spare actor, runs wage days, then puts
#  the party, gold and clock back. Failures are logged as "PARTY FAIL".
#==============================================================================

module DF
  module PartyTest
    def self.run
      @lines = []
      id = (2...$data_actors.size).find { |i| $data_actors[i] && !$game_party.all_members.any? { |a| a.id == i } }
      return ["party test skipped: no spare actor"] unless id
      gold0, total0 = $game_party.gold, DF.cal.total
      $game_party.lose_gold(gold0)
      $game_party.gain_gold(100)

      check("hire fails without gold", DF.hire(id, 500), false)
      check("hire", DF.hire(id, 10), true)
      check("first day paid", $game_party.gold, 90)
      check("in party", $game_party.members.any? { |a| a.id == id }, true)
      check("daily wages", DF.daily_wages, 10)
      check("no double hire", DF.hire(id, 10), false)

      DF.cal.advance(24 * 60)
      check("one day charged", $game_party.gold, 80)
      DF.cal.advance(3 * 24 * 60)
      check("three days charged", $game_party.gold, 50)

      $game_party.lose_gold(45)
      DF.cal.advance(24 * 60)
      check("unpaid hireling leaves", $game_party.members.any? { |a| a.id == id }, false)
      check("wage cleared", DF.hired?(id), false)
      check("gold untouched when unpaid", $game_party.gold, 5)

      check("join is free", DF.join(id), true)
      check("companion has no wage", DF.daily_wages, 0)
      check("dismiss", DF.dismiss(id), true)

      $game_party.lose_gold($game_party.gold)
      $game_party.gain_gold(gold0)
      DF.cal.instance_variable_set(:@total, total0)
      DF.cal.sync
      $game_temp.df_popups = []
      @lines
    end

    def self.check(name, got, want)
      @lines << (got == want ? "party ok: #{name}" :
                 "PARTY FAIL: #{name}: got #{got.inspect}, want #{want.inspect}")
    end
  end
end
