#==============================================================================
# ** Dialogue topics self-test (dev only)
#------------------------------------------------------------------------------
#  DF::TopicsTest.run -> lines. Restores party/guild state it touches.
#  Failures are logged as "TOPICS FAIL".
#==============================================================================

module DF
  module TopicsTest
    LINE_MAX = 44
    T = DF::Topics

    def self.run
      @lines = []
      saved = Marshal.dump($game_party)
      begin
        towns
        guilds_here
        directions
        work
        rumours
        width
        drive
      rescue => e
        check("no exception", "#{e.class}: #{e.message} #{e.backtrace[0]}", nil)
      end
      $game_party = Marshal.load(saved)
      DF::Factions.sync
      @lines
    end

    def self.towns
      t = T.towns
      check("four towns known", t.sort, ["OW: Daggerfall City", "OW: Gothway Garden",
                                         "OW: Sentinel City", "OW: Wayrest City"].sort)
    end

    def self.guilds_here
      check("Sentinel guilds", T.guilds_here("OW: Sentinel City").sort, [42, 410])
      check("Wayrest guilds", T.guilds_here("OW: Wayrest City").sort, [108, 409])
      check("Daggerfall guilds", T.guilds_here("OW: Daggerfall City").sort, [40, 368])
      check("nowhere: no guilds", T.guilds_here("OW: Nowhere"), [])
    end

    def self.directions
      d = T.destinations("OW: Gothway Garden")
      check("directions to the other three towns", d.size, 3)
      check("sorted nearest first", d.map { |e| e[3] } == d.map { |e| e[3] }.sort, true)
      check("each has a bearing and >=1 day", d.all? { |e| e[2].is_a?(String) && !e[2].empty? && e[3] >= 1 }, true)
      check("bearing north-west sanity", T.bearing([10, 10], [0, 0]), "northwest")
      check("bearing due east sanity", T.bearing([0, 0], [10, 0]), "east")
    end

    def self.work
      $game_party.df_guilds.delete(42)
      not_member = T.work_lines("OW: Sentinel City")
      check("work: one box per guild", not_member.size, 2)
      check("work: non-member prompt", not_member.any? { |b| b.include?("Join them") }, true)
      $game_party.df_guilds[42] = [3, DF.cal.abs_day]
      DF::Factions.sync
      member = T.work_lines("OW: Sentinel City")
      check("work: member sees their rank", member.any? { |b| b.include?("You're") }, true)
      check("work: empty town handled", T.work_lines("OW: Nowhere").size >= 1, true)
    end

    def self.rumours
      20.times do
        r = T.rumor("OW: Sentinel City", ["A local line."])
        check("rumour is a non-empty string", r.is_a?(String) && !r.empty?, true) unless r.is_a?(String) && !r.empty?
      end
      check("rumours checked", true, true)
    end

    # Every line that can reach the message window fits its width.
    def self.width
      long = []
      lines = []
      T.towns.each do |here|
        lines.concat(T.work_lines(here))
        T.destinations(here).each { |e| lines << "#{e[1]} lies to the #{e[2]}," }
        5.times { lines << T.rumor(here, ["A local line of flavour here."]) }
      end
      lines.concat(T::GENERIC_RUMORS)
      lines.compact.each { |box| box.split("\n").each { |ln| long << ln if ln.size > LINE_MAX } }
      check("every line fits #{LINE_MAX}", long.uniq, [])
    end

    # Drive the interpreter menu with scripted answers; it must not raise.
    def self.drive
      ip = Game_Interpreter.new
      answers = [0, 1, 0, 2, 3]   # work, directions->first, rumour, never mind
      ip.define_singleton_method(:df_say) { |*_a| nil }
      ip.define_singleton_method(:df_choose) { |*_a| answers.shift || (answers.size) }
      ip.df_topics("OW: Sentinel City", :greeting => "Hello.", :rumors => ["Local."])
      check("menu driven without error", true, true)
    end

    def self.check(name, got, want)
      @lines << (got == want ? "topics ok: #{name}" :
                 "TOPICS FAIL: #{name}: got #{got.inspect}, want #{want.inspect}")
    end
  end
end
