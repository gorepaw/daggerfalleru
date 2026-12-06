#==============================================================================
# ** Economy  (Daggerfalleru)
#------------------------------------------------------------------------------
#  Shop pricing that reacts to the town, the party leader's Mercantile skill and
#  the player's legal reputation ("People of <region>" faction). There is no
#  haggling minigame: the skill and standing ARE the negotiation.
#
#  Buying  (lower is better for the player):
#    base x town markup x standing x mercantile, clamped 0.70 .. 1.75
#  Selling (higher is better):
#    base x town markup x sell ratio, where ratio = 0.40 + mercantile + standing,
#    clamped 0.25 .. 0.60  (so selling is always below buying in the same shop).
#
#  The "town" comes from the shop's map id (general stores and smithies); any
#  other map prices at the neutral default. Nothing in the event data needs to
#  change -- the override reads live state when a shop window opens.
#
#  Mercantile rises each time you buy or sell (see skills.rb), so trading pays
#  for itself over time.
#==============================================================================

module DF
  module Economy
    module_function

    # shop map id -> [town, region faction id]
    MARKETS = {
       9 => [:gothway,    518],  10 => [:gothway,    518],   # Gothway store / smithy
      20 => [:daggerfall, 518],  21 => [:daggerfall, 518],   # Daggerfall store / smithy
      26 => [:sentinel,   523],  27 => [:sentinel,   523],   # Sentinel store / smithy
      33 => [:wayrest,    526],  34 => [:wayrest,    526],   # Wayrest store / smithy
    }

    # Per-town price level. Gothway is a pricey frontier village; Wayrest is a
    # wealthy trade city with cheaper goods; the capitals sit between.
    MARKUP = { :gothway => 1.15, :daggerfall => 1.00, :sentinel => 1.10,
               :wayrest => 0.95, :default => 1.00 }

    SELL_FLOOR, SELL_CEIL = 0.25, 0.60
    BUY_FLOOR,  BUY_CEIL  = 0.70, 1.75

    def clamp(v, lo, hi); v < lo ? lo : (v > hi ? hi : v); end

    def market;    MARKETS[$game_map ? $game_map.map_id : 0]; end
    def town;      (m = market) ? m[0] : :default; end
    def region;    (m = market) ? m[1] : nil; end
    def markup(t = town); MARKUP[t] || 1.0; end

    def mercantile
      a = $game_party && $game_party.leader
      a ? DF.skill("Mercantile", a) : 50
    end

    def legal_rep(r = region); r ? DF.rep(r) : 0; end

    # 0.90 (loved) .. 1.25 (hated). Positive rep discounts gently; a bad name
    # costs you more steeply.
    def standing_factor(rep)
      rep >= 0 ? 1.0 - rep / 1000.0 : 1.0 - rep / 400.0
    end

    def buy_mult(t = town, merc = mercantile, rep = legal_rep)
      f = markup(t) * standing_factor(rep) * (1.0 - (merc - 50) / 250.0)
      clamp(f, BUY_FLOOR, BUY_CEIL)
    end

    def sell_ratio(merc = mercantile, rep = legal_rep)
      bonus = rep >= 0 ? rep / 1000.0 : rep / 500.0
      clamp(0.40 + merc / 400.0 + bonus, SELL_FLOOR, SELL_CEIL)
    end

    def buy_price(base, t = town, merc = mercantile, rep = legal_rep)
      p = (base * buy_mult(t, merc, rep)).round
      p < 1 ? 1 : p
    end

    def sell_price(base, t = town, merc = mercantile, rep = legal_rep)
      p = (base * markup(t) * sell_ratio(merc, rep)).round
      p < 0 ? 0 : p
    end
  end
end

#--- Shop windows: adjust the buy price (display + charge) and the sell price --
class Window_ShopBuy
  alias df_economy_price price
  def price(item)
    DF::Economy.buy_price(df_economy_price(item))
  end
end

class Scene_Shop
  def selling_price
    DF::Economy.sell_price(@item.price)
  end
end
