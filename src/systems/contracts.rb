#==============================================================================
# ** Handmade guild contracts  (Daggerfalleru)
#------------------------------------------------------------------------------
#  A guild's contract board offers its handmade contracts in order, one at a
#  time, to members of a high enough rank. Taking one starts a quest (journal,
#  deadline, rep) and turns its switch ON, which shows the targets on their
#  maps (event pages conditioned on that switch). Each target beaten calls
#  DF::Contracts.kill(key); when all are down (and the hand-in item is held)
#  the guildmaster pays out. A failed contract (deadline) is posted again and
#  keeps the kills already made. The procedural quest generator (Phase 4)
#  will add generated contracts beside these.
#
#  Content files add contracts with DF::Contracts.add({...}); keys:
#    :key, :guild, :rank (min rank), :title, :giver, :days, :switch,
#    :kills (targets to beat), :item (hand-in item name, optional),
#    :gold, :done_rep, :fail_rep, :post (board text, lines), :text (journal),
#    :cleared (journal note when the targets are down), :report (payout talk)
#
#  Events (script command):
#    df_contract_board(41)              the board: take the next contract
#    df_contract_report(41) || df_guildmaster(41)
#                                       guildmaster: pay out a finished one
#                                       first, else the usual join/rank talk
#  Event win branch:  DF::Contracts.kill("fg_cellar")
#==============================================================================

module DF
  module ContractConfig
    MSG = {
      :members_only => "The notices are for guild members. Speak to the\nguildmaster if you want to join.",
      :holding      => "Your name is already on a contract:\n%s.%s",
      :days_left    => " Due in %d days.",
      :due_today    => " Due today.",
      :need_rank    => "One notice is marked \"%s and above\".\nYour rank: %s. Ask the guildmaster about it.",
      :bare         => "The board is bare. Check back another time.",
      :not_done     => "You've still got a contract open:\n%s. Get it done.",
      :paid         => "%d gold paid.",
      :taken        => "You sign your name under the notice.",
    }
    CHOICES = ["Take the contract", "Leave it"]
  end

  module Contracts
    LIST = []

    def self.add(c)
      LIST.reject! { |x| x[:key] == c[:key] }
      LIST << c
      c
    end

    def self.get(key); LIST.find { |c| c[:key] == key.to_s }; end
    def self.for_guild(g); LIST.select { |c| c[:guild] == g }; end
    def self.active(g); for_guild(g).find { |c| DF.quest_active?(c[:key]) }; end

    # Next contract not yet done: [contract, rank_ok] or nil.
    def self.next_open(g)
      c = for_guild(g).find { |x| !DF.quest_done?(x[:key]) }
      c && [c, DF.guild_rank(g) >= c[:rank]]
    end

    def self.item(c)
      c[:item] && $data_items.find { |i| i && i.name == c[:item] }
    end

    def self.ready?(c)
      return false unless c && DF.quest_active?(c[:key])
      return false if DF.quest_stage(c[:key]) < c[:kills]
      it = item(c)
      !c[:item] || (it && $game_party.has_item?(it))
    end

    def self.accept(c)
      kills = DF.quest_failed?(c[:key]) ? DF.quest_stage(c[:key]) : 0
      DF.quest_start(c[:key], c[:title], :giver => c[:giver], :faction => c[:guild], :days => c[:days],
                     :text => c[:text], :done_rep => c[:done_rep], :fail_rep => c[:fail_rep],
                     :switch => c[:switch], :restart => true)
      DF.quest_set_stage(c[:key], kills)
      DF::QuestGen.on_accept(c) if c[:qgen] && defined?(DF::QuestGen)
    end

    # A target beaten. Returns the kills so far.
    def self.kill(key)
      c = get(key)
      return 0 unless c && DF.quest_active?(key)
      n = DF.quest_stage(key) + 1
      DF.quest_set_stage(key, n)
      DF.quest_note(key, c[:cleared]) if n == c[:kills] && c[:cleared]
      n
    end

    def self.pay(c)
      it = item(c)
      $game_party.lose_item(it, 1) if c[:item] && it
      $game_party.gain_gold(c[:gold].to_i)
      DF.quest_done(c[:key], sprintf(ContractConfig::MSG[:paid], c[:gold].to_i))
    end
  end
end

class Game_Interpreter
  def df_contract_board(guild)
    m = DF::ContractConfig::MSG
    g = DF::Factions.guild_id(guild)
    return df_say(m[:members_only]) unless g && DF.member?(g)
    if (c = DF::Contracts.active(g))
      left = DF.quest_days_left(c[:key])
      due = left.nil? ? "" : (left > 0 ? sprintf(m[:days_left], left) : m[:due_today])
      return df_say(sprintf(m[:holding], c[:title], due))
    end
    c, rank_ok = DF::Contracts.next_open(g)
    unless c
      DF::QuestGen.maybe_generate(g) if defined?(DF::QuestGen)
      c, rank_ok = DF::Contracts.next_open(g)
    end
    return df_say(m[:bare]) unless c
    unless rank_ok
      return df_say(sprintf(m[:need_rank], DF::Factions.title(g, c[:rank]), DF::Factions.title(g)))
    end
    df_say(c[:post].join("\n"))
    return unless df_choose(nil, DF::ContractConfig::CHOICES) == 0
    DF::Contracts.accept(c)
    df_say(m[:taken])
  end

  # True when the guildmaster talked about a contract (paid one out, or chased an open one).
  def df_contract_report(guild)
    g = DF::Factions.guild_id(guild)
    c = g && DF::Contracts.active(g)
    return false unless c
    unless DF::Contracts.ready?(c)
      df_say(sprintf(DF::ContractConfig::MSG[:not_done], c[:title]))
      return false
    end
    df_say(c[:report].join("\n"))
    DF::Contracts.pay(c)
    true
  end
end
