#==============================================================================
# ** Crime & the law
#------------------------------------------------------------------------------
#  Skill-checked criminal acts (pickpocketing, breaking & entering) and the
#  consequences: a per-region bounty and a legal reputation.  Legal reputation
#  IS the "People of <region>" faction's rep (Daggerfall's own model), so it
#  rides the existing faction system; the bounty (gold owed to the law) lives
#  on the party.  Only *witnessed* crimes count — an unseen act is one you got
#  away with.
#
#  Regions are the People-of factions: Daggerfall 518 (and Gothway, same
#  region), Sentinel 523, Wayrest 526.  Events pass the region id in, e.g.
#      df_breakin(518, :difficulty => 30)
#      df_pickpocket(523)
#      df_watch(526, :line => "Keep the peace in Wayrest.")
#
#  Getting caught runs the arrest flow (df_arrest): pay the fine, surrender to
#  jail (a timed stay), resist (a guard battle, in the "CRIME: Guard Battle"
#  common event built by tools/data/make_crime.rb), or run for it.
#==============================================================================

module DF
  module Crime
    module_function

    REGION = { :daggerfall => 518, :sentinel => 523, :wayrest => 526 }

    # severity => [bounty gold added, legal-rep delta]
    CRIMES = {
      :trespassing => [15, -3],
      :pickpocket  => [20, -4],
      :theft       => [35, -6],
      :assault     => [60, -10],
      :escape      => [40, -6],
    }

    GOLD_PER_JAIL_DAY = 20      # ~1 day in the cells per 20 gold of fine
    MAX_JAIL_DAYS     = 30
    GUARD_TROOP       = "CRIME: City Guards"
    BATTLE_CE         = "CRIME: Guard Battle"

    def store
      $game_party.df_crime ||= { :bounty => {}, :region => nil }
    end

    def bounty(region);        store[:bounty][region] || 0;                 end
    def add_bounty(region, n); store[:bounty][region] = bounty(region) + n; end
    def clear_bounty(region);  store[:bounty][region] = 0;                  end
    def wanted?(region);       bounty(region) > 0;                          end

    # The region the current arrest is about (set when a crime is caught).
    def region;      store[:region];     end
    def region=(r);  store[:region] = r; end

    def legal_rep(region); DF.rep(region); end

    # A d100 skill check: higher skill (minus difficulty) succeeds more often.
    def skill_roll(skill, actor = nil, difficulty = 0)
      actor ||= $game_party.leader
      rand(100) < (DF.skill(skill, actor) - difficulty)
    end

    # Was the act seen? Low Stealth and a watchful place raise the chance.
    # Always between 2% and 98% so nothing is ever perfectly safe or hopeless.
    def spotted?(actor = nil, watch = 50)
      actor ||= $game_party.leader
      chance = watch - DF.skill("Stealth", actor) / 2
      chance = 2  if chance < 2
      chance = 98 if chance > 98
      rand(100) < chance
    end

    # Apply a witnessed crime: raise the bounty, drop legal rep. Returns [gold, rep].
    def commit(crime, region)
      g, r = CRIMES[crime]
      add_bounty(region, g)
      DF.change_rep(region, r, true)
      [g, r]
    end

    def jail_days(region)
      d = (bounty(region) / GOLD_PER_JAIL_DAY.to_f).ceil
      [[d, 1].max, MAX_JAIL_DAYS].min
    end

    # Pay off the whole bounty if the party can afford it.
    def pay_fine(region)
      f = bounty(region)
      return false if $game_party.gold < f
      $game_party.lose_gold(f)
      clear_bounty(region)
      true
    end

    # Serve the sentence: advance the clock, clear the bounty. Returns days served.
    def serve_time(region)
      d = jail_days(region)
      DF.cal.advance(d * 24 * 60) if defined?(DF.cal) && DF.cal
      clear_bounty(region)
      d
    end

    def guard_troop_id
      t = $data_troops.find { |x| x && x.name == GUARD_TROOP }
      t ? t.id : 0
    end

    def battle_ce_id
      ce = $data_common_events.find { |e| e && e.name == BATTLE_CE }
      ce ? ce.id : 0
    end
  end
end

class Game_Party
  attr_accessor :df_crime
end

#--- the interpreter-side flow -------------------------------------------------
class Game_Interpreter
  # Try to pick an NPC's pocket. Failure is always felt; success may be seen.
  def df_pickpocket(region, opts = {})
    return unless df_choose("They aren't looking. Pick their pocket?",
                            ["Try it", "Leave them be"]) == 0
    c = DF::Crime
    actor = $game_party.leader
    if c.skill_roll("Pickpocket", actor, opts[:difficulty] || 20)
      loot = opts[:gold] || (5 + rand(16))
      $game_party.gain_gold(loot)
      DF.tally("Pickpocket", actor, 5)
      df_say("Your fingers find #{loot} gold. Clean.")
      if c.spotted?(actor, opts[:watch] || 30)
        c.commit(:pickpocket, region)
        df_say("- but a shout goes up behind you!")
        df_arrest(region)
      end
    else
      DF.tally("Pickpocket", actor, 2)
      c.commit(:pickpocket, region)
      df_say("Your hand slips - they seize your wrist!")
      df_arrest(region)
    end
  end

  # Force a locked door with no handmade interior: slip in, grab what you can.
  def df_breakin(region, opts = {})
    return unless df_choose(opts[:prompt] || "The door is locked. Break in?",
                            ["Force the lock", "Leave it"]) == 0
    c = DF::Crime
    actor = $game_party.leader
    if c.skill_roll("Lockpicking", actor, opts[:difficulty] || 30)
      DF.tally("Lockpicking", actor, 5)
      loot = opts[:gold] || (10 + rand(40))
      $game_party.gain_gold(loot)
      df_say(opts[:open_text] || "The lock gives. You slip in and\npocket #{loot} gold.")
      if c.spotted?(actor, opts[:watch] || 25)
        c.commit(:theft, region)
        df_say("A shutter bangs open - someone saw!")
        df_arrest(region)
      end
    else
      DF.tally("Lockpicking", actor, 3)
      df_say(opts[:fail_text] || "The lock holds. You can't crack it.")
      if c.spotted?(actor, opts[:watch] || 25)
        c.commit(:trespassing, region)
        df_say("- and your fumbling drew a watchman's eye.")
        df_arrest(region)
      end
    end
  end

  # A guard: accosts a wanted player, otherwise says their line.
  def df_watch(region, opts = {})
    if DF::Crime.wanted?(region)
      df_arrest(region)
    elsif opts[:line]
      df_say(opts[:line])
    end
  end

  # The arrest. Resolves pay/jail/flee in-line; resisting queues the guard
  # battle common event (a real battle must be an event command, not a script).
  def df_arrest(region)
    $game_temp.reserve_common_event(DF::Crime.battle_ce_id) if df_arrest_prompt(region)
  end

  # Returns true only if the player chose to resist (caller starts the battle).
  def df_arrest_prompt(region)
    c = DF::Crime
    c.region = region
    fine = c.bounty(region)
    df_say("\"Halt! In the name of the law!\"")
    loop do
      opts = []
      opts << "Pay the fine (#{fine} gold)" if fine > 0
      opts << "Surrender"
      opts << "Resist arrest"
      opts << "Run for it"
      case opts[df_choose(nil, opts)]
      when /\APay/
        if c.pay_fine(region)
          df_say("You pay #{fine} gold. \"Stay out of trouble.\"")
        else
          df_say("\"You can't pay? The cells, then.\"")
          df_jail(region)
        end
        return false
      when "Surrender"
        df_jail(region)
        return false
      when "Resist arrest"
        c.commit(:assault, region)
        df_say("Steel rings as you refuse the arrest!")
        return true
      when "Run for it"
        if c.skill_roll("Running", nil, 15)
          g, r = DF::Crime::CRIMES[:escape]
          c.add_bounty(region, g)
          DF.change_rep(region, r, true)
          df_say("You bolt and lose them in the alleys.")
        else
          df_say("They run you down before the gate.")
          df_jail(region)
        end
        return false
      end
    end
  end

  def df_jail(region)
    d = DF::Crime.serve_time(region)
    df_say("You serve #{d} #{d == 1 ? 'day' : 'days'} in the cells,\nthen walk free, your debt paid.")
  end

  # Called by the guard-battle common event's win/lose branches.
  def df_crime_resist_result(won)
    region = DF::Crime.region
    if won
      df_say("You cut your way clear and vanish\ninto the crowd. Still a wanted soul.")
    else
      df_jail(region)
    end
  end
end
