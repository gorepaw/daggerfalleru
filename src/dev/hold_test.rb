#==============================================================================
# ** Privateer's Hold walkthrough (dev only)
#------------------------------------------------------------------------------
#  Used by autotest.rb when logs/autotest.flag says "hold" (bash tools/holdtest.sh).
#  Starts a new game in the hold (tools/data/make_privateers_hold.rb), lets the
#  intro run (name, class pick: Warrior), then visits every event in route
#  order (route_test.rb): it puts the player next to the event and starts it,
#  as if walked up to. The generator already checks that every event is
#  reachable on foot. In a fight it runs below 30% HP, then drinks potions and
#  tries again. Ends with HOLD PASS / HOLD FAIL. Screenshots: logs/hold_*.png.
#==============================================================================

module DF
  module HoldTest
    extend DF::RouteTest
    TAG       = "HOLD"
    MAP_NAME  = "Privateer's Hold"
    TOWN_NAME = "Gothway Garden"
    QUEST     = "ph_escape"
    KEY_NAME  = "Captain's Key"
    STEPS = [
      [:cove,       :shot],
      [:sea_chest,  "PH: Sea chest (weapon)"],
      [:sailor,     "PH: Drowned sailor (clue)"],
      [:grotto,     "PH: Grotto chest"],
      [:rat_1,      "PH: Rat (cove path)"],
      [:rat_2,      "PH: Rat (tunnel)"],
      [:stone,      "PH: Loose stone"],
      [:gate_shut,  "PH: Gate"],
      [:bat_1,      "PH: Giant Bat (hub)"],
      [:hub,        :shot],
      [:bat_2,      "PH: Giant Bat (stores)"],
      [:stores,     "PH: Stores chest"],
      [:imp,        "PH: Imp (bunkroom guard)"],
      [:desk,       "PH: Captain's desk (key)"],
      [:footlocker, "PH: Footlocker (armor)"],
      [:bed,        "PH: Bed (rest)",              [0]],
      [:bunkroom,   :shot],
      [:gate_open,  "PH: Gate"],
      [:hall,       :shot],
      [:exit,       "PH: Exit stairs",             [0]],
      [:town,       :shot],
    ]

    def self.begin
      id = map_id(MAP_NAME)
      unless id && $game_map.map_id == id
        log("HOLD FAIL: new game doesn't start in #{MAP_NAME} (run tools/data/make_privateers_hold.rb)")
        return SceneManager.exit
      end
      a = $game_party.leader
      wid = DF::Character.career_classes.find { |cid, name| name == "Warrior" }
      DF::Character.apply_class(a, wid[0]) if wid
      @gold0 = $game_party.gold
      log("hold: map #{id} start (#{$game_player.x},#{$game_player.y}), #{DF.cal.date_string} #{DF.cal.time_string}")
      start_route
    end

    # Wait for the intro (it ends by starting the quest).
    def self.ready?; DF.quest_active?(QUEST) || DF.quest_done?(QUEST); end

    def self.checks
      a = $game_party.leader
      key = $data_items.compact.find { |i| i.name == KEY_NAME }
      [
        ["picked Warrior", a.class.name == "Warrior"],
        ["armed from the sea chest", !a.weapons.empty?],
        ["armor from the footlocker", !a.armors.empty?],
        ["beat all 5 enemies", @wins >= 5],
        ["key used up", key && !$game_party.has_item?(key)],
        ["found 80+ gold", $game_party.gold >= @gold0 + 80],
        ["quest complete", DF.quest_done?(QUEST)],
        ["walked out to #{TOWN_NAME}", $game_map.map_id == map_id(TOWN_NAME)],
      ]
    end
  end
end
