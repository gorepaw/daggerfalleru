#==============================================================================
# ** Factions, reputation and guild ranks  (Daggerfalleru)
#------------------------------------------------------------------------------
#  All 365 factions of FACTION.TXT (DF::FACTIONS, tools/bake_factions.py) with
#  reputation -100..100 starting from the file. Rules follow Daggerfall Unity's
#  PersistentFactionData / Guild.cs.
#
#  Reputation   DF.rep(id_or_name)
#               DF.change_rep(id, amount)          that faction only
#               DF.change_rep(id, amount, true)    Daggerfall propagation: allies
#                 +amount/2, enemies -amount/2, then the whole hierarchy under its
#                 root (full for the faction itself and the root, half for others);
#                 knightly orders also move "Generic Knightly Order"; gods also
#                 move "Generic Temple".
#  Guilds       Fighters (41), Mages (40), Thieves (42), Dark Brotherhood (108),
#               every knightly order (guild group 9), and the 8 temples (deity
#               factions 21–35; their temple orders count as the deity).
#               10 ranks each (titles from FALL.EXE). Rank r needs rep >= 10*r and
#               among the guild's skills one at RANK_HIGH[r] and another at
#               RANK_LOW[r] or better (party leader's skills). Joining = rank 0.
#               Rank changes are checked at most every 28 days, when you talk
#               to the guildmaster: promotion, demotion or expulsion. Finishing
#               a quest for the guild makes the check due at once (review_due).
#  Event use    Script command:  df_guildmaster(41)   (full join/promotion talk)
#               Conditions:      DF.member?(41)   DF.guild_rank(41) >= 3
#               Mirrors: variables 21-32 = rep, 101-112 = rank (-1 = not a
#               member) for the guilds and temples in MIRROR (docs/ids.md).
#==============================================================================

module DF
  module FactionConfig
    MIN_REP, MAX_REP = -100, 100
    RANK_REP  = [0, 10, 20, 30, 40, 50, 60, 70, 80, 90]
    RANK_HIGH = [22, 23, 31, 39, 47, 55, 63, 71, 79, 87]
    RANK_LOW  = [4, 5, 9, 13, 17, 21, 25, 29, 33, 37]
    RANK_DAYS = 28

    FIGHTERS, MAGES, THIEVES, DARK_BROTHERHOOD = 41, 40, 42, 108
    GENERIC_TEMPLE, GENERIC_KNIGHTLY_ORDER = 450, 844
    GGROUP_KNIGHTLY, GGROUP_HOLY = 9, 17
    TYPE_GOD = 1

    RANK_TITLES = {
      :fighters => %w(Apprentice Journeyman Swordsman Protector Defender Warder Guardian Champion Warrior Master),
      :mages    => ["Apprentice", "Journeyman", "Evoker", "Conjurer", "Magician", "Enchanter", "Warlock",
                    "Wizard", "Master Wizard", "Archmage"],
      :thieves  => ["Apprentice", "Journeyman", "Filcher", "Crook", "Robber", "Bandit", "Thief",
                    "Ringleader", "Mastermind", "Master Thief"],
      :dark_brotherhood => ["Apprentice", "Journeyman", "Operator", "Slayer", "Executioner", "Punisher",
                            "Terminator", "Assassin", "Dark Brother", "Master Assassin"],
      :knightly => ["Aspirant", "Squire", "Gallant", "Chevalier", "Keeper", "Knight Brother", "Commander",
                    "Marshall", "Seneschal", "Paladin"],
      :temple   => %w(Novice Initiate Acolyte Adept Curate Disciple Brother Diviner Master Patriarch),
    }
    GUILD_SKILLS = {
      :fighters => ["Archery", "Axe", "Blunt Weapon", "Giantish", "Long Blade", "Orcish", "Short Blade"],
      :mages    => %w(Alteration Destruction Illusion Mysticism Restoration Thaumaturgy),
      :thieves  => ["Backstabbing", "Climbing", "Lockpicking", "Pickpocket", "Short Blade", "Stealth", "Streetwise"],
      :dark_brotherhood => ["Archery", "Backstabbing", "Climbing", "Critical Strike", "Daedric", "Destruction",
                            "Short Blade", "Stealth", "Streetwise"],
      :knightly => ["Archery", "Critical Strike", "Dragonish", "Etiquette", "Giantish", "Long Blade", "Medical"],
    }
    TEMPLE_SKILLS = {   # deity faction id => skills
      26 => ["Alteration", "Daedric", "Destruction", "Dragonish", "Long Blade", "Running", "Stealth"],      # Akatosh
      21 => ["Axe", "Backstabbing", "Daedric", "Destruction", "Medical", "Restoration", "Short Blade"],     # Arkay
      29 => ["Daedric", "Etiquette", "Illusion", "Lockpicking", "Long Blade", "Nymph", "Orcish", "Restoration"], # Dibella
      27 => ["Alteration", "Daedric", "Impish", "Lockpicking", "Mysticism", "Short Blade", "Thaumaturgy"], # Julianos
      35 => ["Archery", "Climbing", "Daedric", "Destruction", "Dodging", "Dragonish", "Harpy", "Illusion",
             "Jumping", "Running", "Stealth"],                                                             # Kynareth
      24 => ["Archery", "Critical Strike", "Daedric", "Etiquette", "Harpy", "Illusion", "Medical", "Nymph",
             "Restoration", "Streetwise"],                                                                 # Mara
      33 => ["Axe", "Blunt Weapon", "Critical Strike", "Daedric", "Dodging", "Medical", "Restoration"],    # Stendarr
      22 => ["Blunt Weapon", "Centaurian", "Daedric", "Etiquette", "Giantish", "Harpy", "Mercantile",
             "Orcish", "Pickpocket", "Spriggan", "Streetwise", "Thaumaturgy"],                             # Zenithar
    }

    # faction id => [rep variable, rank variable]
    MIRROR = { 41 => [21, 101], 40 => [22, 102], 42 => [23, 103], 108 => [24, 104],
               26 => [25, 105], 21 => [26, 106], 29 => [27, 107], 27 => [28, 108],
               35 => [29, 109], 24 => [30, 110], 33 => [31, 111], 22 => [32, 112] }

    MSG = {
      :ask_join     => "Do you wish to join %s?",
      :welcome      => "Welcome to %s. You start as %s.",
      :not_ready    => "You need more skill in our arts, and a better name with us, before we can take you.",
      :member_menu  => "What can I do for you, %s?",
      :too_soon     => "It's too soon to talk about your rank. Come back in %d days.",
      :no_change    => "Your standing hasn't changed. Keep working.",
      :promoted     => "You have been promoted to %s!",
      :demoted      => "You have been demoted to %s.",
      :expelled     => "You have been expelled from %s.",
      :left         => "You are no longer a member of %s.",
    }
    CHOICES_JOIN   = ["Join", "Not now"]
    CHOICES_MEMBER = ["Ask about my rank", "Leave the guild", "Goodbye"]
  end

  module Factions
    include FactionConfig

    def self.data(id); DF::FACTIONS[id]; end
    def self.name(id); (d = data(id)) ? d[0] : "?"; end

    def self.id(x)
      return x if x.is_a?(Integer)
      @by_name ||= Hash[DF::FACTIONS.map { |fid, d| [d[0].downcase, fid] }]
      @by_name[x.to_s.downcase]
    end

    def self.reps; $game_party.df_reps; end

    def self.rep(x)
      fid = id(x)
      return 0 unless fid && data(fid)
      reps.key?(fid) ? reps[fid] : data(fid)[3]
    end

    def self.set_rep(fid, value)
      return unless data(fid)
      reps[fid] = [[value, MIN_REP].max, MAX_REP].min
      sync(fid)
    end

    def self.change_rep(x, amount, propagate = false)
      fid = id(x)
      d = data(fid)
      return false unless d
      unless propagate
        set_rep(fid, rep(fid) + amount)
        return true
      end
      (d[8] + d[9]).each_with_index do |other, i|
        change_rep(other, i < d[8].size ? amount / 2 : -amount / 2)
      end
      if d[6] == GGROUP_KNIGHTLY
        change_rep(fid, amount)
        change_rep(GENERIC_KNIGHTLY_ORDER, amount, true) unless fid == GENERIC_KNIGHTLY_ORDER
      else
        root = fid
        root = data(root)[2] while data(data(root)[2]) && root != DARK_BROTHERHOOD
        if data(root)[10].empty?
          change_rep(fid, amount)
        else
          propagate_down(root, fid, amount)
        end
        change_rep(GENERIC_TEMPLE, amount, true) if d[1] == TYPE_GOD
      end
      true
    end

    def self.propagate_down(node, target, amount)
      d = data(node)
      return unless d
      change_rep(node, (node == target || d[2] == 0) ? amount : amount / 2)
      d[10].each { |c| propagate_down(c, target, amount) }
    end

    #--- guilds ---------------------------------------------------------------
    # Guild faction a faction belongs to (temple orders -> their deity), or nil.
    def self.guild_id(x)
      fid = id(x)
      d = data(fid)
      return nil unless d
      return fid if [FIGHTERS, MAGES, THIEVES, DARK_BROTHERHOOD].include?(fid) || TEMPLE_SKILLS[fid]
      return fid if d[6] == GGROUP_KNIGHTLY
      if d[6] == GGROUP_HOLY
        up = fid
        up = data(up)[2] while data(up) && !TEMPLE_SKILLS[up] && data(up)[2] != 0
        return up if TEMPLE_SKILLS[up]
      end
      nil
    end

    def self.kind(gid)
      case gid
      when FIGHTERS then :fighters
      when MAGES then :mages
      when THIEVES then :thieves
      when DARK_BROTHERHOOD then :dark_brotherhood
      else TEMPLE_SKILLS[gid] ? :temple : :knightly
      end
    end

    def self.skills(gid)
      names = TEMPLE_SKILLS[gid] || GUILD_SKILLS[kind(gid)]
      names.map { |n| DF::Skills.id(n) }.compact
    end

    def self.guilds; $game_party.df_guilds; end
    def self.member?(x); (g = guild_id(x)) && guilds.key?(g); end
    def self.rank(x); (g = guild_id(x)) && guilds[g] ? guilds[g][0] : -1; end
    def self.title(gid, rank = rank(gid)); rank >= 0 ? RANK_TITLES[kind(gid)][rank] : nil; end
    def self.today; DF.cal.abs_day; end
    def self.player; $game_party.leader; end

    def self.high_low(gid, r)
      high = low = 0
      skills(gid).each do |s|
        v = player.df_skill(s)
        if v >= RANK_HIGH[r] then high += 1
        elsif v >= RANK_LOW[r] then low += 1
        end
      end
      [high, low]
    end

    def self.qualifies?(gid, r)
      high, low = high_low(gid, r)
      rep(gid) >= RANK_REP[r] && high >= 1 && high + low >= 2
    end

    # Highest rank the player qualifies for; -1 = none.
    def self.calc_rank(gid)
      r = 0
      r += 1 while r < RANK_REP.size && qualifies?(gid, r)
      r - 1
    end

    def self.eligible?(x); (g = guild_id(x)) && qualifies?(g, 0); end

    def self.join(x)
      g = guild_id(x)
      return false unless g && !member?(g) && qualifies?(g, 0)
      guilds[g] = [0, today]
      sync(g)
      true
    end

    def self.leave(x)
      g = guild_id(x)
      return false unless g && guilds.delete(g)
      sync(g)
      true
    end

    # Makes the next rank check happen now instead of RANK_DAYS after the last
    # one (finishing a quest for the guild does this; see quests.rb).
    def self.review_due(x)
      g = guild_id(x)
      return false unless g && guilds[g]
      guilds[g][1] = [guilds[g][1], today - RANK_DAYS].min
      true
    end

    # Daggerfall's rank check. Returns [:too_soon, days_left], [:no_change],
    # [:promoted, rank], [:demoted, rank] or [:expelled].
    def self.update_rank(x)
      g = guild_id(x)
      return [:not_member] unless g && guilds[g]
      rank, last = guilds[g]
      wait = last + RANK_DAYS - today
      return [:too_soon, wait] if wait > 0
      new_rank = calc_rank(g)
      return [:no_change] if new_rank == rank
      if new_rank < 0
        guilds.delete(g)
        sync(g)
        return [:expelled]
      end
      guilds[g] = [new_rank, today]
      sync(g)
      [new_rank > rank ? :promoted : :demoted, new_rank]
    end

    def self.sync(fid = nil)
      return unless $game_variables
      (fid ? [[fid, MIRROR[fid]]] : MIRROR.to_a).each do |f, vars|
        next unless vars
        $game_variables[vars[0]] = rep(f)
        $game_variables[vars[1]] = guilds[f] ? guilds[f][0] : -1
      end
    end
  end

  def self.rep(x);                         Factions.rep(x);                         end
  def self.change_rep(x, n, prop = false); Factions.change_rep(x, n, prop);         end
  def self.member?(x);                     Factions.member?(x);                     end
  def self.guild_rank(x);                  Factions.rank(x);                        end
  def self.join_guild(x);                  Factions.join(x);                        end
end

class Game_Party
  def df_reps;   @df_reps   ||= {}; end
  def df_guilds; @df_guilds ||= {}; end
end

module DataManager
  class << self
    alias df_factions_setup_new_game setup_new_game
    def setup_new_game
      df_factions_setup_new_game
      DF::Factions.sync
    end
  end
end

#--- the guildmaster conversation --------------------------------------------
class Game_Interpreter
  def df_say(text)
    $game_message.add(text)
    wait_for_message
  end

  def df_choose(text, choices)
    $game_message.add(text) if text
    $game_message.choices.replace(choices)
    $game_message.choice_cancel_type = choices.size
    picked = choices.size - 1
    $game_message.choice_proc = Proc.new { |n| picked = n }
    wait_for_message
    picked
  end

  def df_guildmaster(faction)
    f = DF::Factions
    m = DF::FactionConfig::MSG
    g = f.guild_id(faction)
    return df_say("(df_guildmaster: #{faction} is not a guild)") unless g
    name = f.name(g)
    unless f.member?(g)
      return unless df_choose(sprintf(m[:ask_join], name), DF::FactionConfig::CHOICES_JOIN) == 0
      return df_say(m[:not_ready]) unless f.join(g)
      return df_say(sprintf(m[:welcome], name, f.title(g)))
    end
    case df_choose(sprintf(m[:member_menu], f.title(g)), DF::FactionConfig::CHOICES_MEMBER)
    when 0
      result, value = f.update_rank(g)
      case result
      when :too_soon then df_say(sprintf(m[:too_soon], value))
      when :no_change then df_say(m[:no_change])
      when :promoted then df_say(sprintf(m[:promoted], f.title(g, value)))
      when :demoted then df_say(sprintf(m[:demoted], f.title(g, value)))
      when :expelled then df_say(sprintf(m[:expelled], name))
      end
    when 1
      f.leave(g)
      df_say(sprintf(m[:left], name))
    end
  end
end
