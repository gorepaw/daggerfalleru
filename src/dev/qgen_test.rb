#==============================================================================
# ** Quest generator self-test (dev only)
#------------------------------------------------------------------------------
#  DF::QGenTest.run -> lines. Restores the party, switches and clock.
#  Failures are logged as "QGEN FAIL".
#==============================================================================

module DF
  module QGenTest
    GUILD = 41
    LINE_MAX = 44

    def self.run
      @lines = []
      saved = [Marshal.dump($game_party), Marshal.dump($game_switches),
               Marshal.dump($game_self_switches), DF.cal.total]
      begin
        registry
        travel
        DF::Contracts.for_guild(GUILD).each { |c| finish(c, :done) unless c[:qgen] }
        $game_party.df_guilds[GUILD] = [0, DF.cal.abs_day]
        rotation
        persistence
        kinds
        escort_death
        mages
        expiry
        $game_party.df_guilds[GUILD] = [2, DF.cal.abs_day]
        check("rank 2 reaches tier 4", sample_tiers(40).max, 4)
      rescue => e
        check("no exception", "#{e.class}: #{e.message} #{e.backtrace[0]}", nil)
      end
      $game_party = Marshal.load(saved[0])
      $game_switches = Marshal.load(saved[1])
      $game_self_switches = Marshal.load(saved[2])
      DF.cal.instance_variable_set(:@total, saved[3])
      DF.cal.sync
      DF::Factions.sync
      $game_temp.df_popups = []
      @lines
    end

    def self.q; DF::QuestGen; end

    def self.registry
      spots = q::PLACES.values.map { |p| p[:spots] }.flatten
      check("spots registered", spots.size >= 20, true)
      check("all four kinds", spots.map { |s| s[:kind] }.uniq.sort_by(&:to_s), q::KINDS.sort_by(&:to_s))
      sws = spots.map { |s| s[:switch] }
      check("switches unique, 401-500", sws.uniq.size == sws.size && sws.all? { |s| s.between?(401, 500) }, true)
      missing = []
      q::PLACES.each_value do |p|
        mid = q.map_id(p[:map])
        missing << p[:map] unless mid
        missing << p[:ow] if p[:ow] && !q.ow_pos(p[:ow])
        p[:spots].each do |s|
          missing << s[:event_name] if mid && !q.spot_event_id(mid, s[:event_name])
          missing << s[:troop] if s[:kind] == :slay && !$data_troops.find { |t| t && t.name == s[:troop] }
        end
      end
      check("maps, overworld events, spot events, troops exist", missing, [])
      check("quest items exist", [q::PARCEL_ITEM, q::GOODS_ITEM].all? { |n| q.item(n) }, true)
      check("mages guild registered", q::GUILDS.key?(40), true)
      check("mages templates exist", q::TEMPLATES.any? { |t| t[:guilds] && t[:guilds].include?(40) }, true)
      [42, 410, 108, 409, 368].each do |gid|
        check("guild #{gid} registered", q::GUILDS.key?(gid), true)
        check("guild #{gid} templates exist", q::TEMPLATES.any? { |t| t[:guilds] && t[:guilds].include?(gid) }, true)
      end
    end

    def self.travel
      home = q::GUILDS[GUILD][:ow]
      check("local place: no travel", q.round_trip_days(home, nil), 0)
      dag  = q.round_trip_days(home, "OW: Daggerfall City")
      sent = q.round_trip_days(home, "OW: Sentinel City")
      # Gothway -> Daggerfall is an all-overland leg on the full-scale map
      # (~42 tiles each way); Sentinel lies across the Iliac Bay.
      check("Daggerfall round trip 2-30 days", dag.between?(2, 30), true)
      check("Sentinel further than Daggerfall", sent > dag, true)
    end

    # Rank 0: many contracts in a row. Tiers, repeats, deadlines, text width.
    def self.rotation
      seen, tiers, long, bad_days, repeats = [], [], [], [], 0
      30.times do
        c = q.maybe_generate(GUILD) or break
        place, spot = q.find_spot(c[:qgen_spot])
        repeats += 1 if seen.last == spot[:key]
        seen << spot[:key]
        tiers << place[:tier]
        want = q::SITE_DAYS + q.round_trip_days(q::GUILDS[GUILD][:ow], place[:ow])
        bad_days << c[:key] if c[:days] != want
        (c[:post] + c[:report] + c[:spot_lines]).each { |l| long << l if l.size > LINE_MAX }
        DF::Contracts.accept(c)
        finish(c, :done)
      end
      check("30 contracts generated", seen.size, 30)
      check("rank 0 stays within tier 2", tiers.max <= 2, true)
      check("no spot twice in a row", repeats, 0)
      check("varied spots", seen.uniq.size >= 6, true)
      check("deadline = site days + round trip", bad_days, [])
      check("message lines fit (#{LINE_MAX})", long.uniq, [])
    end

    def self.persistence
      c = q.maybe_generate(GUILD)
      DF::Contracts.accept(c)
      $game_party = Marshal.load(Marshal.dump($game_party))
      check("generated contract survives save/load", DF::Contracts.active(GUILD) && DF::Contracts.active(GUILD)[:key], c[:key])
      check("board holds one contract", q.maybe_generate(GUILD), nil)
      finish(c, :done)
    end

    # Each kind once: accept, meet the goal, get paid.
    def self.kinds
      ip = Game_Interpreter.new
      def ip.df_say(*a); nil; end
      parcel, goods = q.item(q::PARCEL_ITEM), q.item(q::GOODS_ITEM)
      q::KINDS.each do |kind|
        c = generate_kind(kind) or (check("#{kind} generated", nil, true); next)
        DF::Contracts.accept(c)
        check("#{kind}: spot shown", $game_switches[c[:switch]], true)
        if kind == :deliver
          check("deliver: parcel given", $game_party.has_item?(parcel), true)
          $game_party.lose_item(parcel, 1)
          ip.instance_variable_set(:@map_id, 999); ip.instance_variable_set(:@event_id, 1)
          check("deliver: refused without parcel", ip.df_qgen_spot(c[:qgen_spot]), false)
          check("deliver: contact stays", $game_self_switches[[999, 1, "A"]], false)
          $game_party.gain_item(parcel, 1)
        end
        if kind == :slay
          q.spot_kill(c[:qgen_spot])
        else
          ip.instance_variable_set(:@map_id, 999); ip.instance_variable_set(:@event_id, 2)
          check("#{kind}: spot works", ip.df_qgen_spot(c[:qgen_spot]), true)
          check("#{kind}: spot hides", $game_self_switches[[999, 2, "A"]], true)
        end
        check("deliver: parcel handed over", $game_party.has_item?(parcel), false) if kind == :deliver
        check("fetch: goods carried", $game_party.has_item?(goods), true) if kind == :fetch
        check("escort: companion joined", c[:escort_joined] && $game_party.members.any? { |a| a.id == c[:escort_joined] }, true) if kind == :escort
        check("#{kind}: ready to report", DF::Contracts.ready?(c), true)
        gold = $game_party.gold
        DF::Contracts.pay(c)
        check("#{kind}: paid #{c[:gold]}", $game_party.gold - gold, c[:gold])
        check("#{kind}: done, spot hidden", [DF.quest_done?(c[:key]), $game_switches[c[:switch]]], [true, false])
        check("fetch: goods handed in", $game_party.has_item?(goods), false) if kind == :fetch
        check("escort: companion left", $game_party.members.any? { |a| a.id == c[:escort_joined] }, false) if kind == :escort
      end
    end

    # A delivery runs out of time: dropped from the board, parcel taken back.
    def self.expiry
      c = generate_kind(:deliver)
      DF::Contracts.accept(c)
      DF.cal.advance((c[:days] + 1) * 24 * 60)
      check("expired", DF.quest_failed?(c[:key]), true)
      check("failed contract not posted again", (n = DF::Contracts.next_open(GUILD)) && n[0][:key], nil)
      fresh = q.maybe_generate(GUILD)
      check("new contract after failure", fresh && fresh[:key] != c[:key], true)
      check("leftover parcel removed", $game_party.has_item?(q.item(q::PARCEL_ITEM)), false)
      $game_party.df_qgen_contracts.clear
    end

    # An escortee dying mid-trip fails the escort and drops them from the party.
    def self.escort_death
      c = generate_kind(:escort) or return check("escort death: generated", nil, true)
      DF::Contracts.accept(c)
      ip = Game_Interpreter.new
      def ip.df_say(*a); nil; end
      ip.instance_variable_set(:@map_id, 999)
      ip.instance_variable_set(:@event_id, 5)
      ip.df_qgen_spot(c[:qgen_spot])
      aid = c[:escort_joined]
      check("escort death: joined", aid && $game_party.all_members.any? { |a| a.id == aid }, true)
      $game_actors[aid].hp = 0 if aid
      q.check_escort_deaths
      check("escort death: quest failed", DF.quest_failed?(c[:key]), true)
      check("escort death: escortee dropped", $game_party.all_members.any? { |a| a.id == aid }, false)
      $game_party.df_qgen_contracts.clear
    end

    # The Mages Guild (faction 40) generates its own contracts from its own
    # templates, reusing the shared dungeon spots.
    def self.mages
      $game_party.df_guilds[40] = [0, DF.cal.abs_day]
      c = nil
      40.times { $game_party.df_qgen_contracts.clear; c = q.maybe_generate(40); break if c }
      check("mages contract generated", !c.nil?, true)
      if c
        check("mages contract giver", c[:giver], "Magister Vanicia Dulin")
        _, spot = q.find_spot(c[:qgen_spot])
        check("mages contract uses a real spot", !spot.nil?, true)
      end
      $game_party.df_qgen_contracts.clear
      $game_party.df_guilds.delete(40)
    end

    def self.generate_kind(kind)
      40.times do
        $game_party.df_qgen_contracts.clear
        c = q.maybe_generate(GUILD)
        return c if c && c[:qgen_kind] == kind
      end
      nil
    end

    def self.sample_tiers(n)
      tiers = []
      n.times do
        $game_party.df_qgen_contracts.clear
        c = q.maybe_generate(GUILD) or next
        tiers << q.find_spot(c[:qgen_spot])[0][:tier]
      end
      $game_party.df_qgen_contracts.clear
      tiers
    end

    def self.finish(c, state)
      DF.quest_start(c[:key], c[:title], :switch => c[:switch]) unless DF.quest_active?(c[:key])
      state == :done ? DF.quest_done(c[:key]) : DF.quest_fail(c[:key])
    end

    def self.check(name, got, want)
      @lines << (got == want ? "qgen ok: #{name}" :
                 "QGEN FAIL: #{name}: got #{got.inspect}, want #{want.inspect}")
    end
  end
end
