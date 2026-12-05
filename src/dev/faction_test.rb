#==============================================================================
# ** Faction self-test (dev only)
#------------------------------------------------------------------------------
#  DF::FactionTest.run -> lines. Restores reps, guilds, skills and the clock.
#  Failures are logged as "FACTION FAIL".
#==============================================================================

module DF
  module FactionTest
    def self.run
      @lines = []
      f = DF::Factions
      lead = $game_party.leader
      saved = [Marshal.dump($game_party.df_reps), Marshal.dump($game_party.df_guilds),
               lead.df_skills.dup, DF.cal.total]

      check("365 factions", DF::FACTIONS.size, 365)
      check("name lookup", f.id("The Fighters Guild"), 41)
      check("starting rep from file", f.rep("Sheogorath"), 10)
      check("temple order -> deity", f.guild_id(82), 21)
      check("Fighters guild kind", f.kind(41), :fighters)
      check("Arkay rank 0 title", f.title(21, 0), "Novice")

      f.change_rep(41, 10, true)
      check("propagate: guild +10", f.rep(41), 10)
      check("propagate: child +5", f.rep(849), 5)
      f.change_rep(41, 500)
      check("rep clamps at 100", f.rep(41), 100)
      f.set_rep(41, 0)

      fs = f.skills(41)
      fs.each { |s| lead.df_set_skill(s, 3) }
      check("can't join without skills", f.join(41), false)
      lead.df_set_skill(fs[0], 22)
      lead.df_set_skill(fs[1], 4)
      check("join with one high + one low", f.join(41), true)
      check("rank 0", f.rank(41), 0)
      check("rank var mirrored", $game_variables[101], 0)

      lead.df_set_skill(fs[0], 31)
      lead.df_set_skill(fs[1], 9)
      f.set_rep(41, 25)
      check("too soon", f.update_rank(41)[0], :too_soon)
      DF.cal.advance(28 * 24 * 60)
      check("promoted to rank 2 after 28 days", f.update_rank(41), [:promoted, 2])
      check("title", f.title(41), "Swordsman")
      f.set_rep(41, -5)
      DF.cal.advance(28 * 24 * 60)
      check("expelled below rep 0", f.update_rank(41), [:expelled])
      check("not a member", f.member?(41), false)

      $game_party.instance_variable_set(:@df_reps, Marshal.load(saved[0]))
      $game_party.instance_variable_set(:@df_guilds, Marshal.load(saved[1]))
      lead.instance_variable_set(:@df_skills, saved[2])
      DF.cal.instance_variable_set(:@total, saved[3])
      DF.cal.sync
      f.sync
      $game_temp.df_popups = []
      @lines
    end

    def self.check(name, got, want)
      @lines << (got == want ? "faction ok: #{name}" :
                 "FACTION FAIL: #{name}: got #{got.inspect}, want #{want.inspect}")
    end
  end
end
