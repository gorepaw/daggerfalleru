#==============================================================================
# ** Gothway Garden walkthrough (dev only)
#------------------------------------------------------------------------------
#  Used by autotest.rb when logs/autotest.flag says "town" (bash tools/towntest.sh).
#  Starts a new game at the town's west gate with 300 gold (skips the hold),
#  then talks to everyone and uses every service in route order
#  (route_test.rb): store and smithy shops, temple healing, donation and
#  joining, the Fighters Guild, the inn's room and rumors, a locked house,
#  the store locked at night, the east road to the orchard and back, the west road. Ends with TOWN PASS / TOWN FAIL.
#  Screenshots: logs/town_*.png.
#==============================================================================

module DF
  module TownTest
    extend DF::RouteTest
    TAG       = "TOWN"
    TOWN_NAME = "Gothway Garden"
    HOLD_NAME = "Privateer's Hold"
    ARRIVAL   = [5, 18]
    TEMPLE, GUILD = 21, 41
    STEPS = [
      [:arrive,         :shot],
      [:guard,          "GG: Gate guard (west)"],
      [:notice,         "GG: Town notice"],
      [:well,           "GG: Well"],
      [:child,          "GG: Child"],
      [:beggar,         "GG: Beggar",                  [0]],
      [:vendor,         "GG: Fruit seller"],
      [:farmer,         "GG: Farmer"],
      [:townswoman,     "GG: Townswoman"],
      [:east_guard,     "GG: Gate guard (east)"],
      [:square,         :shot],
      [:store_door,     "GG: Door: Gothway General Store"],
      [:store,          :shot],
      [:shopkeeper,     "GG: Shopkeeper"],
      [:store_exit,     "GG: Exit"],
      [:smithy_door,    "GG: Door: Gothway Smithy"],
      [:smithy,         :shot],
      [:smith,          "GG: Blacksmith"],
      [:smithy_exit,    "GG: Exit"],
      [:temple_door,    "GG: Door: Gothway Temple of Arkay"],
      [:temple,         :shot],
      [:healing,        "GG: Priest of Arkay",         [0]],
      [:donate,         "GG: Priest of Arkay",         [1]],
      [:join_temple,    "GG: Priest of Arkay",         [2, 0]],
      [:acolyte,        "GG: Acolyte"],
      [:temple_exit,    "GG: Exit"],
      [:guild_door,     "GG: Door: Gothway Fighters Guild"],
      [:guild,          :shot],
      [:join_guild,     "GG: Guildmaster",             [0]],
      [:member,         "GG: Guild member"],
      [:board,          "GG: Contract board",          [1]],
      [:drill,          "GG: Training post",           [0]],
      [:guild_exit,     "GG: Exit"],
      [:inn_door,       "GG: Door: Gothway Inn"],
      [:inn,            :shot],
      [:news,           "GG: Innkeeper",               [1]],
      [:room,           "GG: Innkeeper",               [0]],
      [:patron,         "GG: Patron (sailor)"],
      [:traveler,       "GG: Traveler"],
      [:inn_exit,       "GG: Exit"],
      [:night,          :shot],
      [:store_shut,     "GG: Door: Gothway General Store"],
      [:after_shut,     proc { DF::TownTest.note_shut }],
      [:house,          "GG: Door: House (Aldane)"],
      [:east_road,      "GG: Road east"],
      [:orchard,        :shot],
      [:orchard_east,   "GG: Orchard road east"],
      [:orchard_west,   "GG: Orchard road west (to town)"],
      [:stay,           "GG: Road west (to the hold)", [1]],
      [:to_hold,        "GG: Road west (to the hold)", [0]],
    ]

    def self.begin
      id = map_id(TOWN_NAME)
      unless id
        log("TOWN FAIL: no map #{TOWN_NAME}")
        return SceneManager.exit
      end
      warrior = $data_classes.compact.find { |c| c.name == "Warrior" }
      DF::Character.apply_class($game_party.leader, warrior.id) if warrior
      skip_hold_intro
      $game_map.setup(id)
      $game_player.moveto(*ARRIVAL)
      $game_player.set_direction(6)
      $game_player.refresh
      $game_party.gain_gold(300)
      @gold0, @rep0, @min0 = $game_party.gold, DF.rep(TEMPLE), DF.cal.total
      log("town: map #{id}, #{DF.cal.date_string} #{DF.cal.time_string}, gold #{@gold0}")
      start_route
    end

    def self.note_shut
      @shut = map_name == TOWN_NAME && !DF.cal.shop_open?(:default)
      log("  store shut at #{DF.cal.time_string}: #{@shut}")
    end

    def self.checks
      [
        ["visited all 5 interiors", ["Gothway Inn", "Gothway General Store", "Gothway Smithy",
                                     "Gothway Temple of Arkay", "Gothway Fighters Guild"].all? { |n| visited?(n) }],
        ["joined the Fighters Guild", DF.member?(GUILD)],
        ["joined the temple", DF.member?(TEMPLE)],
        ["donation raised temple rep", DF.rep(TEMPLE) > @rep0],
        ["paid for healing, donation, room, beggar (81 gold)", $game_party.gold == @gold0 - 81],
        ["slept at the inn (8+ hours passed)", DF.cal.total - @min0 >= 8 * 60],
        ["store locked at night", @shut],
        ["road west leads back to the hold", $game_map.map_id == map_id(HOLD_NAME)],
      ]
    end
  end
end
