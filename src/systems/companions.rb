#==============================================================================
# ** Companions: premade recruits in the city inns  (Daggerfalleru)
#------------------------------------------------------------------------------
#  Sits on top of the party/hire system (systems/party.rb): DF.hire for paid
#  hirelings, DF.join for free story companions. This module owns the roster of
#  premade companions (content/companions.rb) and the inn recruiting flow.
#
#  Each city inn has:
#    - a "sellswords" board: a rotating few hireable mercs drawn from that city's
#      pool (df_hire_board(city)). The pool and the rotation differ per city, so
#      travelling turns up different faces. Rotates every ROTATE_DAYS days.
#    - one or more standing merc NPCs (df_recruit(key)): a named hireling you can
#      walk up to and hire directly. Hidden (self switch A) once hired.
#    - optionally a free story companion (df_companion(key)): joins for nothing
#      once its gate is met. Hidden once it has joined.
#
#  Data lives in content/companions.rb: DF::Companions::HIRELINGS, ::STORY.
#  The actors themselves are written by tools/data/make_companions.rb.
#==============================================================================

module DF
  module CompanionsConfig
    FIRST_HIRELING_ACTOR = 20    # hireling actors occupy 20..(20+N-1)
    FIRST_STORY_ACTOR    = 80    # story companions occupy 80..
    SHOW_PER_CITY        = 4     # mercs shown on a city board at once
    ROTATE_DAYS          = 3     # the board reshuffles this often
    MSG = {
      :board_intro  => "Sellswords for hire. Who catches your eye?",
      :board_empty  => "No sellswords are drinking here today.\nTry another city, or come back later.",
      :confirm      => "Take %s on for %d gold a day?",
      :hired        => "\"%s. Lead on.\"",
      :party_full   => "You've all the hands you can pay for.\n(Dismiss one first.)",
      :no_gold      => "You can't cover even the first day's wage.",
      :already      => "%s is already with you.",
      :leave        => "Leave",
      :back         => "Back",
      :hire         => "Hire",
      :story_have   => "%s is already at your side.",
    }
    CHOICES_CONFIRM = [MSG[:hire], MSG[:back]]
  end

  module Companions
    include CompanionsConfig
    module_function

    def hirelings;  defined?(HIRELINGS) ? HIRELINGS : []; end
    def story;      defined?(STORY)     ? STORY     : []; end

    def entry(key);       hirelings.find { |e| e[:key] == key.to_s }; end
    def story_entry(key); story.find     { |e| e[:key] == key.to_s }; end
    def actor_id(key)
      e = entry(key) || story_entry(key)
      e && e[:actor_id]
    end

    # In the party now (as leader, companion or hireling)?
    def in_party?(aid)
      $game_party && $game_party.all_members.any? { |a| a.id == aid }
    end

    def recruited?(e); in_party?(e[:actor_id]) || DF.hired?(e[:actor_id]); end

    # Hirelings whose home city this is, not standing NPCs, not already recruited.
    def city_pool(city)
      hirelings.select { |e| e[:city] == city.to_s && !e[:standing] && !recruited?(e) }
    end

    # The rotating board for a city: up to SHOW_PER_CITY, stable within a period.
    def board_available(city)
      pool = city_pool(city)
      return pool if pool.size <= SHOW_PER_CITY
      period = ($game_party && defined?(DF.cal)) ? (DF.cal.day_count / ROTATE_DAYS) : 0
      pool.sort_by { |e| (e[:actor_id] * 131 + period * 977) % 100000 }.first(SHOW_PER_CITY)
    end

    def party_full?
      $game_party.df_wages.size >= DF::PartyConfig::MAX_HIRELINGS
    end

    # Tries to hire one entry. Returns a symbol: :ok, :full, :gold, :have, :fail.
    def hire_entry(e)
      return :have if recruited?(e)
      return :full if party_full?
      return :gold if $game_party.gold < e[:wage]
      DF.hire(e[:actor_id], e[:wage]) ? :ok : :fail
    end

    def escorts; defined?(ESCORTS) ? ESCORTS : []; end

    # Begin an escort: take a free escortee from the pool, name it for the quest
    # target, level it to the party leader (so it survives), and join it as a
    # follower. Returns the actor id, or nil if the pool is exhausted.
    def take_escortee(target_name)
      e = escorts.find { |x| !in_party?(x[:actor_id]) }
      return nil unless e
      a = $game_actors[e[:actor_id]]
      a.name = target_name if target_name && a.respond_to?(:name=)
      lead = $game_party.leader
      a.change_level(lead.level, false) if lead && lead.level > a.level
      DF.join(e[:actor_id])
      e[:actor_id]
    end

    # End an escort: the escortee leaves the party.
    def release_escortee(aid)
      DF.dismiss(aid) if aid && in_party?(aid)
    end

    # Story gate: :none always, :guild any guild member, :mainquest switch 21.
    def story_ready?(e)
      case e[:gate]
      when :guild     then $game_party.df_guilds && !$game_party.df_guilds.empty?
      when :mainquest then $game_switches[21]
      else true
      end
    end
  end
end

#==============================================================================
# ** Event commands
#==============================================================================
class Game_Interpreter
  # The sellswords board in a city inn. city is a key like "daggerfall".
  def df_hire_board(city)
    c = DF::CompanionsConfig
    m = c::MSG
    list = DF::Companions.board_available(city)
    return df_say(m[:board_empty]) if list.empty?
    loop do
      labels = list.map { |e| "#{e[:name]} - #{e[:race]} #{e[:class_name]}  (#{e[:wage]}g)" }
      labels << m[:leave]
      i = df_choose(m[:board_intro], labels)
      break if i >= list.size
      e = list[i]
      df_say(e[:bio])
      next unless df_choose(sprintf(m[:confirm], e[:name], e[:wage]), c::CHOICES_CONFIRM) == 0
      case DF::Companions.hire_entry(e)
      when :ok   then df_say(sprintf(m[:hired], e[:name])); list.delete(e)
      when :full then df_say(m[:party_full])
      when :gold then df_say(m[:no_gold])
      when :have then df_say(sprintf(m[:already], e[:name])); list.delete(e)
      else            df_say(sprintf(m[:already], e[:name]))
      end
      break if list.empty?
    end
  end

  # A standing hireling NPC: hire this one merc. Hidden (self switch A) once hired.
  def df_recruit(key)
    c = DF::CompanionsConfig
    m = c::MSG
    e = DF::Companions.entry(key) or return df_say("(df_recruit: no companion #{key})")
    return df_companion_vanish if DF::Companions.recruited?(e)
    df_say(e[:bio])
    return unless df_choose(sprintf(m[:confirm], e[:name], e[:wage]), c::CHOICES_CONFIRM) == 0
    case DF::Companions.hire_entry(e)
    when :ok   then df_say(sprintf(m[:hired], e[:name])); df_companion_vanish
    when :full then df_say(m[:party_full])
    when :gold then df_say(m[:no_gold])
    else            df_say(sprintf(m[:already], e[:name]))
    end
  end

  # A free story companion. Joins for nothing once its gate is met.
  def df_companion(key)
    m = DF::CompanionsConfig::MSG
    e = DF::Companions.story_entry(key) or return df_say("(df_companion: no companion #{key})")
    return df_companion_vanish if DF::Companions.in_party?(e[:actor_id])
    unless DF::Companions.story_ready?(e)
      return df_say(e[:wait] || "\"Perhaps another time.\"")
    end
    df_say(e[:bio])
    choices = [e[:yes] || "\"Join me.\"", e[:no] || "Not now"]
    return unless df_choose(nil, choices) == 0
    DF.join(e[:actor_id])
    df_say(e[:join] || sprintf("%s joins you.", e[:name]))
    df_companion_vanish
  end

  # Hide the event that is running this (set self switch A) and refresh the map.
  def df_companion_vanish
    return unless @event_id && @event_id > 0
    $game_self_switches[[@map_id, @event_id, "A"]] = true
    $game_map.need_refresh = true
  end
end

#==============================================================================
# ** After every battle: an escortee who died fails their escort quest.
#==============================================================================
module BattleManager
  class << self
    alias df_escort_battle_end battle_end
    def battle_end(result)
      df_escort_battle_end(result)
      DF::QuestGen.check_escort_deaths if defined?(DF::QuestGen)
    end
  end
end
