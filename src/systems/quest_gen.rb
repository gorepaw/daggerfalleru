#==============================================================================
# ** Procedural quest generator  (Daggerfalleru)
#------------------------------------------------------------------------------
#  Generates guild contracts from templates, using quest spots in existing
#  dungeons.  Generated quests behave like handmade contracts (systems/
#  contracts.rb): they appear on the guild's contract board after all handmade
#  contracts are completed, and use the same accept/kill/pay flow.
#
#  Content files register dungeons and templates:
#    DF::QuestGen.dungeon(:key => "...", :map => "...", ...)
#    DF::QuestGen.template(:min_rank => 0, :guilds => [41], ...)
#  See content/quest_spots.rb for the registrations and
#  tools/data/make_quest_spots.rb for the event placement.
#
#  Spot events on dungeon maps call:
#    DF::QuestGen.spot_kill("spot_key")
#  when the player defeats the target.
#==============================================================================

module DF
  module QuestGen
    DUNGEONS  = {}
    TEMPLATES = []

    def self.dungeon(d)
      DUNGEONS[d[:key]] = d
    end

    def self.template(t)
      TEMPLATES << t
    end

    #--------------------------------------------------------------------------
    # Generate a new contract for the guild if possible.  Called by the
    # contract board (contracts.rb) when no handmade contracts remain.
    #--------------------------------------------------------------------------
    def self.maybe_generate(guild)
      return if DF::Contracts.active(guild)
      has_open = DF::Contracts::LIST.any? do |c|
        c[:qgen] && c[:guild] == guild &&
          !DF.quest_done?(c[:key]) && !DF.quest_failed?(c[:key])
      end
      return if has_open

      rank   = DF.guild_rank(guild)
      region = guild_region(guild)
      return unless region

      tier   = [rank + 2, 2].max
      viable = DUNGEONS.values.select do |d|
        d[:region] == region && d[:tier] <= tier && d[:spots] && !d[:spots].empty?
      end
      return if viable.empty?

      viable_t = TEMPLATES.select do |t|
        t[:min_rank] <= rank && (t[:guilds].nil? || t[:guilds].include?(guild))
      end
      return if viable_t.empty?

      dun  = viable.sample
      spot = dun[:spots].sample
      tmpl = viable_t.sample

      counter = next_counter
      key  = sprintf("qgen_%d_%d", guild, counter)
      gold = tmpl[:gold_base] + rank * tmpl[:gold_rank]
      days = tmpl[:days]

      title = sprintf(tmpl[:titles].sample, dun[:short_name])

      enemy_cap = spot[:enemy_name].sub(/\A./) { |m| m.upcase }
      post = [
        sprintf("%s %s reported in", tmpl[:post_headers].sample, enemy_cap),
        sprintf("%s.", dun[:short_name]),
        sprintf("%d days. %d gold.", days, gold)
      ]

      text   = sprintf(tmpl[:journal], dun[:short_name], spot[:enemy_name])
      report = tmpl[:reports].sample

      c = {
        :key => key, :guild => guild, :rank => 0,
        :title => title, :giver => guildmaster_name(guild),
        :days => days, :switch => spot[:switch],
        :kills => 1, :gold => gold,
        :done_rep => tmpl[:done_rep], :fail_rep => tmpl[:fail_rep],
        :post => post, :text => text,
        :cleared => tmpl[:cleared],
        :report => report,
        :qgen => true, :qgen_spot => spot[:key]
      }
      DF::Contracts.add(c)
      c
    end

    #--------------------------------------------------------------------------
    # Called by Contracts.accept for generated quests.  Clears the spot
    # event's self-switch A so the enemy reappears for the new quest.
    #--------------------------------------------------------------------------
    def self.on_accept(c)
      spot = spot_data(c[:qgen_spot])
      return unless spot
      dun = dungeon_for_spot(c[:qgen_spot])
      return unless dun
      map_id = find_map(dun[:map])
      return unless map_id
      ev_id = spot_event_id(map_id, spot[:event_name])
      $game_self_switches[[map_id, ev_id, "A"]] = false if ev_id
    end

    #--------------------------------------------------------------------------
    # Called by quest spot events when the player defeats a target.
    #--------------------------------------------------------------------------
    def self.spot_kill(spot_key)
      c = DF::Contracts::LIST.find do |x|
        x[:qgen_spot] == spot_key && DF.quest_active?(x[:key])
      end
      return 0 unless c
      DF::Contracts.kill(c[:key])
    end

    #--------------------------------------------------------------------------
    # Helpers
    #--------------------------------------------------------------------------
    def self.spot_data(spot_key)
      DUNGEONS.each_value do |d|
        next unless d[:spots]
        d[:spots].each { |s| return s if s[:key] == spot_key }
      end
      nil
    end

    def self.dungeon_for_spot(spot_key)
      DUNGEONS.each_value do |d|
        next unless d[:spots]
        return d if d[:spots].any? { |s| s[:key] == spot_key }
      end
      nil
    end

    def self.find_map(name)
      $data_mapinfos.keys.find { |k| $data_mapinfos[k].name == name }
    end

    def self.spot_event_id(map_id, event_name)
      @ev_cache ||= {}
      ck = [map_id, event_name]
      return @ev_cache[ck] if @ev_cache.key?(ck)
      map = load_data(sprintf("Data/Map%03d.rvdata2", map_id))
      ev = map.events.values.find { |e| e.name == event_name }
      @ev_cache[ck] = ev ? ev.id : nil
    end

    def self.next_counter
      $game_party.df_qgen_counter = ($game_party.df_qgen_counter || 0) + 1
    end

    GUILD_REGIONS  = { 41 => :gothway }
    GUILDMASTERS   = { 41 => "Guildmaster Brannoc Hale" }

    def self.guild_region(guild); GUILD_REGIONS[guild]; end
    def self.guildmaster_name(guild); GUILDMASTERS[guild] || "the guildmaster"; end
  end
end

class Game_Party
  def df_qgen_counter; @df_qgen_counter ||= 0; end
  def df_qgen_counter=(n); @df_qgen_counter = n; end
end
