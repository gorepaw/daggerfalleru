#==============================================================================
# ** Economy self-test (dev only)
#------------------------------------------------------------------------------
#  DF::EconomyTest.run -> lines. Pure maths on DF::Economy (no shop UI, no party
#  mutation): every call passes town / mercantile / rep explicitly. Failures are
#  logged as "ECON FAIL".
#==============================================================================

module DF
  module EconomyTest
    E = DF::Economy

    def self.run
      @lines = []
      begin
        markets
        buying
        selling
        no_arbitrage
        clamps
      rescue => e
        check("no exception", "#{e.class}: #{e.message} #{e.backtrace[0]}", nil)
      end
      @lines
    end

    # Each shop map resolves to a town with a markup; the default is neutral.
    def self.markets
      check("Daggerfall store is a market", E::MARKETS[20][0], :daggerfall)
      check("Wayrest smithy is a market",   E::MARKETS[34][0], :wayrest)
      check("unknown map -> no markup diff", E.markup(:default), 1.0)
      check("Gothway dearer than Wayrest",  E.markup(:gothway) > E.markup(:wayrest), true)
    end

    # Buying: skill and good standing lower the price; a bad name raises it.
    def self.buying
      base = 100
      neutral = E.buy_price(base, :daggerfall, 50, 0)
      check("neutral buy ~ base", neutral, 100)
      good = E.buy_price(base, :daggerfall, 100, 100)   # master trader, loved
      bad  = E.buy_price(base, :daggerfall, 0, -100)    # unskilled, hated
      check("skill+standing cut the price", good < neutral, true)
      check("no skill + bad name raise it",  bad > neutral, true)
      # Town markup moves the price even at equal skill/standing.
      check("Wayrest cheaper than Gothway",
            E.buy_price(base, :wayrest, 50, 0) < E.buy_price(base, :gothway, 50, 0), true)
    end

    # Selling: better skill / standing fetch more; a floor/ceiling bound it.
    def self.selling
      base = 100
      poor = E.sell_price(base, :daggerfall, 0, -50)
      rich = E.sell_price(base, :daggerfall, 100, 100)
      check("skill+standing raise sell", rich > poor, true)
      check("sell never exceeds 60% x markup", rich <= (base * E.markup(:daggerfall) * E::SELL_CEIL).round, true)
    end

    # You can never buy and immediately resell at a profit in the same shop.
    def self.no_arbitrage
      worst = true
      [[:gothway, 518], [:daggerfall, 518], [:sentinel, 523], [:wayrest, 526]].each do |t, _|
        [[0, -100], [50, 0], [100, 100]].each do |merc, rep|
          b = E.buy_price(1000, t, merc, rep)
          s = E.sell_price(1000, t, merc, rep)
          worst = false if s >= b
        end
      end
      check("same-shop sell < buy, every case", worst, true)
    end

    def self.clamps
      # Absurd inputs stay inside the documented bands.
      check("buy mult floored", E.buy_mult(:wayrest, 100, 100) >= E::BUY_FLOOR, true)
      check("buy mult capped",  E.buy_mult(:gothway, 0, -100) <= E::BUY_CEIL, true)
      check("sell ratio floored", E.sell_ratio(0, -100) >= E::SELL_FLOOR, true)
      check("sell ratio capped",  E.sell_ratio(100, 100) <= E::SELL_CEIL, true)
      check("buy price never below 1", E.buy_price(0, :daggerfall, 100, 100), 1)
    end

    def self.check(name, got, want)
      @lines << (got == want ? "econ ok: #{name}" :
                 "ECON FAIL: #{name}: got #{got.inspect}, want #{want.inspect}")
    end
  end
end
