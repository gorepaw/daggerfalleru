#==============================================================================
# ** Fighters Guild contracts walkthrough (dev only)
#------------------------------------------------------------------------------
#  Used by autotest.rb when logs/autotest.flag says "guild" (bash tools/guildtest.sh).
#  Starts a new game in the Gothway guild hall as a Warrior kitted out like
#  after the hold (steel weapon, leather, potions), joins the guild and plays
#  the three contracts of src/content/gothway_contracts.rb in route order
#  (route_test.rb): store cellar rats, orchard orc, promotion to
#  Journeyman, smugglers in Privateer's Hold. Ends with GUILD PASS / GUILD FAIL.
#  Screenshots: logs/guild_*.png.
#==============================================================================

module DF
  module GuildTest
    extend DF::RouteTest
    TAG        = "GUILD"
    GUILD      = 41
    HALL_NAME  = "Gothway Fighters Guild"
    START      = [9, 9]
    CONTRACTS  = %w(fg_cellar fg_orchard fg_smugglers)
    PAY        = 30 + 60 + 120
    open_hours = lambda { |key, h| proc { DF.rest_until(h, false) unless DF.cal.shop_open?(key) } }
    STEPS = [
      [:hall,          :shot],
      [:board_closed,  "GG: Contract board"],
      [:join,          "GG: Guildmaster",                 [0]],
      [:take_cellar,   "GG: Contract board",              [0]],
      [:board_busy,    "GG: Contract board"],
      [:chased,        "GG: Guildmaster",                 [2]],
      [:hall_exit,     "GG: Exit"],
      [:store_hours,   open_hours.call(:default, 8)],
      [:store_door,    "GG: Door: Gothway General Store"],
      [:cellar_stairs, "GG: Cellar stairs"],
      [:cellar,        :shot],
      [:rat_1,         "GG: Cellar rat 1"],
      [:rat_2,         "GG: Cellar rat 2"],
      [:rat_3,         "GG: Cellar rat 3"],
      [:stairs_up,     "GG: Stairs up"],
      [:store_exit,    "GG: Exit"],
      [:guild_hours,   open_hours.call(:guild, 12)],
      [:guild_door,    "GG: Door: Gothway Fighters Guild"],
      [:report_cellar, "GG: Guildmaster"],
      [:take_orchard,  "GG: Contract board",              [0]],
      [:hall_exit_2,   "GG: Exit"],
      [:east_road,     "GG: Road east"],
      [:orchard,       :shot],
      [:orc,           "GG: Orc"],
      [:orchard_hand,  "GG: Orchard hand"],
      [:back_to_town,  "GG: Orchard road west (to town)"],
      [:farmer,        "GG: Farmer"],
      [:guild_hours_2, open_hours.call(:guild, 12)],
      [:guild_door_2,  "GG: Door: Gothway Fighters Guild"],
      [:report_orchard, "GG: Guildmaster"],
      [:board_rank,    proc { DF::GuildTest.note_rank }],
      [:board_locked,  "GG: Contract board"],
      [:promotion,     "GG: Guildmaster",                 [0]],
      [:take_smugglers, "GG: Contract board",             [0]],
      [:hall_exit_3,   "GG: Exit"],
      [:west_road,     "GG: Road west (to the hold)",     [0]],
      [:ow_to_hold,    proc { DF::GuildTest.warp("Privateer's Hold", 26, 5) }],
      [:smuggler_1,    "PH: Smuggler (stair hall)"],
      [:smuggler_2,    "PH: Smuggler (hub)"],
      [:chief,         "PH: Smuggler Chief (cove)"],
      [:cove,          :shot],
      [:climb_out,     "PH: Exit stairs",                 [0]],
      [:ow_to_town,    proc { DF::GuildTest.warp("Gothway Garden", 5, 18) }],
      [:guild_hours_3, open_hours.call(:guild, 12)],
      [:guild_door_3,  "GG: Door: Gothway Fighters Guild"],
      [:report_smugglers, "GG: Guildmaster"],
      [:board_bare,    "GG: Contract board"],
      [:journal,       proc { SceneManager.call(Scene_DFJournal) }],
    ]

    def self.begin
      id = map_id(HALL_NAME)
      unless id
        log("GUILD FAIL: no map #{HALL_NAME} (run tools/data/make_gothway.rb)")
        return SceneManager.exit
      end
      a = $game_party.leader
      warrior = $data_classes.compact.find { |c| c.name == "Warrior" }
      DF::Character.apply_class(a, warrior.id) if warrior
      kit(a)
      skip_hold_intro
      $game_map.setup(id)
      $game_player.moveto(*START)
      $game_player.set_direction(8)
      $game_player.refresh
      @gold0, @rep0 = $game_party.gold, DF.rep(GUILD)
      log("guild: map #{id}, #{DF.cal.date_string} #{DF.cal.time_string}, gold #{@gold0}, rep #{@rep0}")
      start_route
    end

    # What the hold would have given: the steel weapon for the best weapon skill, leather, potions.
    def self.kit(a)
      best = [["Steel Longsword", "Long Blade"], ["Steel Shortsword", "Short Blade"], ["Steel Axe", "Axe"],
              ["Steel Mace", "Blunt Weapon"]].map { |wn, sk| [$data_weapons.find { |w| w && w.name == wn }, DF.skill(sk, a)] }
      w = best.select { |x, _| x && a.equippable?(x) }.max_by { |_, v| v }
      if w
        $game_party.gain_item(w[0], 1)
        a.change_equip(0, w[0])
      end
      ["Leather Cuirass", "Leather Helm"].each do |n|
        arm = $data_armors.find { |x| x && x.name == n }
        next unless arm && a.equippable?(arm)
        $game_party.gain_item(arm, 1)
        a.change_equip(arm.etype_id, arm)
      end
      potion = $data_items.find { |i| i && i.name == "Potion of Minor Health" }
      $game_party.gain_item(potion, 6) if potion
    end

    def self.warp(name, x, y)
      id = map_id(name)
      $game_player.reserve_transfer(id, x, y, 6)
    end

    def self.note_rank
      log("  rep #{DF.rep(GUILD)}, rank #{DF.guild_rank(GUILD)} #{DF::Factions.title(GUILD)}, " \
          "skills #{DF::Factions.skills(GUILD).map { |s| "#{DF::SkillConfig::NAMES[s]} #{$game_party.leader.df_skill(s)}" }.join(', ')}")
    end

    def self.checks
      ledger = $data_items.find { |i| i && i.name == "Smuggler's Ledger" }
      [
        ["joined the Fighters Guild", DF.member?(GUILD)],
        ["all three contracts done", CONTRACTS.all? { |k| DF.quest_done?(k) }],
        ["promoted to Journeyman", DF.guild_rank(GUILD) >= 1],
        ["paid #{PAY} gold or more", $game_party.gold >= @gold0 + PAY],
        ["ledger handed in", ledger && !$game_party.has_item?(ledger)],
        ["contract switches off", [401, 402, 403].none? { |s| $game_switches[s] }],
        ["rep up by 18+", DF.rep(GUILD) >= @rep0 + 18],
        ["back in the guild hall", map_name == HALL_NAME],
      ]
    end
  end
end
