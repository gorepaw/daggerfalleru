#==============================================================================
# ** Procedural quest generator  (Daggerfalleru)
#------------------------------------------------------------------------------
#  Generates guild contracts from templates, using quest spots in existing
#  dungeons and towns.  Generated contracts appear on a guild's contract board
#  once its handmade contracts (systems/contracts.rb) are all done, and use the
#  same accept / target / pay flow.  They are kept in the save file.
#
#  Quest kinds (a template and a spot must share one):
#    :slay     beat the creature at the spot
#    :fetch    open the chest at the spot, bring the goods to the guildmaster
#    :rescue   free the captive at the spot
#    :deliver  carry a sealed parcel to the contact at the spot (a town inn)
#    :escort   reach the person at the spot; they join as a follower and you
#              walk them back to the guild hall (the guildmaster report is the
#              drop-off). Uses the companion/follower system.
#
#  Deadlines and pay grow with the round trip from the guild's town to the
#  spot's place, walked on the overworld at Daggerfall's on-foot rates.
#
#  Content files register guilds, places and templates:
#    DF::QuestGen.guild(41, :master => "...", :ow => "OW: Gothway Garden")
#    DF::QuestGen.place(:key => "...", :map => "...", :tier => 1, :spots => [...])
#    DF::QuestGen.template(:kind => :slay, :min_rank => 0, ...)
#  See content/quest_spots.rb.  tools/data/make_quest_spots.rb reads the same
#  registrations and places the spot events.
#
#  Spot events call (script command):
#    DF::QuestGen.spot_kill("spot_key")    slay spots, after a won battle
#    df_qgen_spot("spot_key")              fetch / rescue / deliver spots
#==============================================================================

module DF
  module QuestGenConfig
    RECENT       = 4      # spots kept out of rotation after use
    SITE_DAYS    = 3      # days allowed at the destination (plus local walking)
    GOLD_PER_DAY = 12     # extra pay per day of round-trip travel
    TIER_OVER_RANK = 2    # places up to guild rank + this tier are offered
    PARCEL_ITEM  = "Sealed Parcel"     # key items made by make_quest_spots.rb
    GOODS_ITEM   = "Recovered Goods"
    MSG = {
      :parcel_given => "You are handed a sealed parcel.",
      :no_parcel    => "\"You've nothing for me, stranger.\"",
    }
  end

  module QuestGen
    include QuestGenConfig
    GUILDS    = {}
    PLACES    = {}
    TEMPLATES = []
    KINDS     = [:slay, :fetch, :rescue, :deliver, :escort]

    def self.guild(id, g);  GUILDS[id] = g;        end
    def self.place(p);      PLACES[p[:key]] = p;   end
    def self.template(t);   TEMPLATES << t;        end

    def self.contracts; $game_party.df_qgen_contracts; end

    #--------------------------------------------------------------------------
    # Post a new contract for the guild if it has none open.  Called by the
    # contract board when no handmade contract remains.
    #--------------------------------------------------------------------------
    def self.maybe_generate(guild)
      return nil unless GUILDS[guild]
      prune(guild)
      return nil if contracts.any? { |c| c[:guild] == guild }
      c = generate(guild)
      contracts << c if c
      c
    end

    def self.generate(guild)
      g     = GUILDS[guild]
      rank  = DF.guild_rank(guild)
      temps = TEMPLATES.select { |t| t[:min_rank] <= rank && (t[:guilds].nil? || t[:guilds].include?(guild)) }
      pairs = open_spots(rank + TIER_OVER_RANK, temps.map { |t| t[:kind] }.uniq)
      return nil if pairs.empty?

      recent = $game_party.df_qgen_recent
      kinds  = pairs.map { |_, s| s[:kind] }.uniq
      kind   = (kinds.size > 1 ? kinds - [recent[:kind]] : kinds).sample
      place, spot = pairs.select { |_, s| s[:kind] == kind }.sample
      tmpl   = temps.select { |t| t[:kind] == kind }.sample

      travel = round_trip_days(g[:ow], place[:ow])
      days   = SITE_DAYS + travel
      gold   = tmpl[:gold_base] + rank * tmpl[:gold_rank] + travel * GOLD_PER_DAY
      vars   = { :place => place[:name], :days => days, :gold => gold,
                 :target => (spot[:target] || (tmpl[:targets] || [""]).sample) }
      vars[:Target] = vars[:target].sub(/\A./) { |m| m.upcase }

      recent[:spots] = ([spot[:key]] + recent[:spots])[0, RECENT]
      recent[:kind]  = kind
      key = sprintf("qgen_%d_%d", guild, $game_party.df_qgen_counter += 1)
      {
        :key => key, :guild => guild, :rank => 0,
        :title => fmt(tmpl[:titles].sample, vars), :giver => g[:master],
        :days => days, :switch => spot[:switch], :kills => 1, :gold => gold,
        :item => (kind == :fetch ? GOODS_ITEM : nil),
        :done_rep => tmpl[:done_rep], :fail_rep => tmpl[:fail_rep],
        :post => tmpl[:post].map { |l| fmt(l, vars.merge(:header => tmpl[:post_headers].sample)) },
        :text => fmt(tmpl[:journal], vars), :cleared => fmt(tmpl[:cleared], vars),
        :report => tmpl[:reports].sample,
        :spot_lines => (tmpl[:spot_lines] || [[]]).sample.map { |l| fmt(l, vars) },
        :qgen => true, :qgen_spot => spot[:key], :qgen_kind => kind,
      }
    end

    # [place, spot] pairs a contract could use now: tier allowed, kind has a
    # template, spot not in use by another quest, not used recently (unless
    # nothing else is left).
    def self.open_spots(max_tier, kinds)
      all = []
      PLACES.each_value do |p|
        next if p[:tier] > max_tier
        p[:spots].each do |s|
          all << [p, s] if kinds.include?(s[:kind]) && !$game_switches[s[:switch]]
        end
      end
      fresh = all.reject { |_, s| $game_party.df_qgen_recent[:spots].include?(s[:key]) }
      fresh.empty? ? all : fresh
    end

    # Drop the guild's finished and failed contracts (the journal keeps their
    # record) and any quest items no open contract needs any more.
    def self.prune(guild)
      contracts.each do |c|
        next unless c[:guild] == guild && c[:qgen_kind] == :escort && c[:escort_joined]
        DF::Companions.release_escortee(c[:escort_joined]) if DF.quest_done?(c[:key]) || DF.quest_failed?(c[:key])
      end
      contracts.reject! { |c| c[:guild] == guild && (DF.quest_done?(c[:key]) || DF.quest_failed?(c[:key])) }
      [[PARCEL_ITEM, :deliver], [GOODS_ITEM, :fetch]].each do |name, kind|
        next if contracts.any? { |c| c[:qgen_kind] == kind && DF.quest_active?(c[:key]) }
        it = item(name)
        $game_party.lose_item(it, 99) if it
      end
    end

    #--------------------------------------------------------------------------
    # Called by Contracts.accept.  Brings the spot's event back for the new
    # contract and hands over the parcel for a delivery.
    #--------------------------------------------------------------------------
    def self.on_accept(c)
      place, spot = find_spot(c[:qgen_spot])
      return unless spot
      map_id = map_id(place[:map])
      ev_id = map_id && spot_event_id(map_id, spot[:event_name])
      $game_self_switches[[map_id, ev_id, "A"]] = false if ev_id
      if c[:qgen_kind] == :deliver && (it = item(PARCEL_ITEM)) && !$game_party.has_item?(it)
        $game_party.gain_item(it, 1)
      end
    end

    # Called by Contracts.pay after a generated contract is paid out. An escort
    # job ends: the escortee leaves the party.
    def self.on_pay(c)
      DF::Companions.release_escortee(c[:escort_joined]) if c[:qgen_kind] == :escort && c[:escort_joined]
    end

    # If an escortee has died, the escort fails and they leave the party. Called
    # after every battle (and safe to call anywhere).
    def self.check_escort_deaths
      return unless $game_party
      contracts.each do |c|
        next unless c[:qgen_kind] == :escort && c[:escort_joined] && DF.quest_active?(c[:key])
        a = $game_actors[c[:escort_joined]]
        next unless a && a.dead? && $game_party.all_members.include?(a)
        DF.quest_fail(c[:key])
        DF::Skills.popup(sprintf("%s has died. The escort has failed.", a.name)) if defined?(DF::Skills)
        DF::Companions.release_escortee(c[:escort_joined])
        c[:escort_joined] = nil
      end
    end

    # A slay target beaten (or another spot's goal met).  Returns kills so far.
    def self.spot_kill(spot_key)
      c = active_for(spot_key)
      c ? DF::Contracts.kill(c[:key]) : 0
    end

    def self.active_for(spot_key)
      contracts.find { |x| x[:qgen_spot] == spot_key && DF.quest_active?(x[:key]) }
    end

    #--------------------------------------------------------------------------
    # Travel: trace the straight line between two overworld events, adding up
    # each tile's minutes (DF::Travel): on foot over land, by boat over the
    # open sea (the player never walks across the Iliac Bay).  Whole days,
    # there and back.
    #--------------------------------------------------------------------------
    def self.round_trip_days(from, to)
      a, b = ow_pos(from), ow_pos(to)
      return 0 unless a && b
      (2 * line_minutes(a, b) / DF::CalendarConfig::MINUTES_PER_DAY.to_f).ceil
    end

    def self.line_minutes(a, b)
      w, h = ow_size
      steps = (b[0] - a[0]).abs + (b[1] - a[1]).abs
      scale = DF::CalendarConfig::WORLD_W.to_f / w
      total = 0.0
      steps.times do |i|
        t = (i + 0.5) / steps
        x = (a[0] + (b[0] - a[0]) * t).round
        y = (a[1] + (b[1] - a[1]) * t).round
        climate = DF::Travel.climate_at(x, y, w, h)
        ship    = climate == DF::Travel::OCEAN   # cross open water by boat, not on foot
        total += DF::Travel.minutes_per_pixel(climate, :foot, ship, false) * scale
      end
      total
    end

    def self.ow_map
      @ow_map ||= load_data(sprintf("Data/Map%03d.rvdata2", DF::CalendarConfig::OVERWORLD_MAPS.first))
    end
    def self.ow_size; [ow_map.width, ow_map.height]; end

    # Position of a named overworld event (nil = a local place: no travel).
    def self.ow_pos(name)
      return nil unless name
      @ow_pos ||= {}
      return @ow_pos[name] if @ow_pos.key?(name)
      ev = ow_map.events.values.find { |e| e.name == name }
      @ow_pos[name] = ev && [ev.x, ev.y]
    end

    #--------------------------------------------------------------------------
    # Helpers
    #--------------------------------------------------------------------------
    def self.fmt(str, vars)
      str.to_s.gsub(/\{(\w+)\}/) { vars.key?($1.to_sym) ? vars[$1.to_sym].to_s : $& }
    end

    def self.find_spot(spot_key)
      PLACES.each_value do |p|
        s = p[:spots].find { |x| x[:key] == spot_key }
        return [p, s] if s
      end
      nil
    end

    def self.item(name); $data_items.find { |i| i && i.name == name }; end

    def self.map_id(name)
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
  end
end

class Game_Party
  def df_qgen_contracts; @df_qgen_contracts ||= []; end
  def df_qgen_recent;    @df_qgen_recent ||= { :spots => [], :kind => nil }; end
  def df_qgen_counter;   @df_qgen_counter ||= 0; end
  def df_qgen_counter=(n); @df_qgen_counter = n; end
end

class Game_Interpreter
  # Fetch, rescue and deliver spots.  On success the event's self switch A
  # goes ON (its blank page hides it); otherwise it stays for another try.
  def df_qgen_spot(spot_key)
    q = DF::QuestGen
    c = q.active_for(spot_key)
    return false unless c
    if c[:qgen_kind] == :deliver
      parcel = q.item(DF::QuestGenConfig::PARCEL_ITEM)
      unless parcel && $game_party.has_item?(parcel)
        df_say(DF::QuestGenConfig::MSG[:no_parcel])
        return false
      end
      $game_party.lose_item(parcel, 1)
    elsif c[:qgen_kind] == :fetch
      goods = q.item(DF::QuestGenConfig::GOODS_ITEM)
      $game_party.gain_item(goods, 1) if goods
    elsif c[:qgen_kind] == :escort
      _, spot = q.find_spot(spot_key)
      aid = DF::Companions.take_escortee(spot && spot[:target])
      c[:escort_joined] = aid if aid
    end
    df_say(c[:spot_lines].join("\n")) unless c[:spot_lines].empty?
    q.spot_kill(spot_key)
    $game_self_switches[[@map_id, @event_id, "A"]] = true
    true
  end
end
