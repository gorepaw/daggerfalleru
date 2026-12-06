#==============================================================================
# ** Main-quest Act 1 playthrough self-test (dev only)
#------------------------------------------------------------------------------
#  DF::MainQuestTest.run -> lines. Drives the real Act 1 talk/letter content
#  (src/content/main_quest.rb) through the canonical path a player walks across
#  Gothway and the four castles, simulating only the dungeon quest-stage bumps
#  that happen off-screen at the crypt/barrow/Shedungent spots. Confirms that
#  Act 1 is completable end to end and that out-of-order talks do nothing.
#  Restores party, quests, switches and variables. Failures log "MQ FAIL".
#
#  Note on the stage machine: MainQuest stages are a high-water mark (past? is
#  index-based), so when the castle hands out several court letters at once an
#  earlier "...done" advance() can no-op while past? still reports it reached --
#  that is by design, and this test exercises exactly that realistic path.
#==============================================================================

module DF
  module MainQuestTest
    MQ = DF::MainQuest

    def self.run
      @lines = []
      saved = [Marshal.dump($game_party), Marshal.dump($game_switches),
               Marshal.dump($game_variables), DF.cal.instance_variable_get(:@total)]
      begin
        reset
        prologue
        gating_before_start
        court_letters
        lhotun
        morgiah
        aubki_nulfaga
        medora
        mynisera
        act1_finale
        underking
        barenziah
        dust_spine
        act2_finale
        act3
        act3_finale
        endings
      rescue => e
        check("no exception", "#{e.class}: #{e.message} #{e.backtrace[0]}", nil)
      end
      $game_party     = Marshal.load(saved[0])
      $game_switches  = Marshal.load(saved[1])
      $game_variables = Marshal.load(saved[2])
      DF.cal.instance_variable_set(:@total, saved[3])
      DF.cal.sync
      MQ.sync
      @lines
    end

    #--- scripted interpreter: df_say is a no-op, df_choose pops a queue --------
    def self.ip
      @ip ||= begin
        q = (@choices ||= [])
        i = Game_Interpreter.new
        i.define_singleton_method(:df_say)    { |*_a| nil }
        i.define_singleton_method(:df_choose) { |*_a| q.empty? ? 0 : q.shift }
        i
      end
    end

    # Each talk gets exactly the choices it needs; the queue is reset (mutated in
    # place so df_choose's captured array stays the same one) so an unconsumed
    # pick never drifts into the next talk.
    def self.talk(key, *picks)
      @choices.clear; @choices.concat(picks)
      ip.instance_exec(&DF::MQContent.talk(key))
    end
    def self.letter(key); ip.df_mq_letter(key); end
    def self.queue(*picks); @choices.clear; @choices.concat(picks); end

    def self.reset
      @choices = []
      @ip = nil
      $game_party.instance_variable_set(:@df_main_quest, {})
      $game_party.instance_variable_set(:@df_quests, {})
      MQ.sync
    end

    #--- the playthrough --------------------------------------------------------
    def self.prologue
      check("fresh game at :start", MQ.stage, :start)
      MQ.advance(:hold_escaped)                      # Privateer's Hold exit event
      check("escaped the hold", MQ.stage, :hold_escaped)
      check("quest not yet active (switch 21)", $game_switches[MQ::SWITCH_ACTIVE], false)
      letter(:brisienna)                             # Brisienna's letter, in the inn
      check("Brisienna's letter received", MQ.past?(:brisienna_letter), true)
      check("quest now active (switch 21)", $game_switches[MQ::SWITCH_ACTIVE], true)
      talk(:brisienna)                               # meet Brisienna in Gothway
      check("met Brisienna", MQ.past?(:brisienna_met), true)
      check("Brisienna briefing done", DF.quest_done?("mq_brisienna"), true)
    end

    # Court NPCs ignore you until Brisienna has sent you to them.
    def self.gating_before_start
      # (re-run after a reset-to-brisienna_met state would be ideal, but here we
      #  just confirm a not-yet-unlocked NPC starts nothing at this point)
      talk(:medora)                                  # tower still sealed: no quest
      check("Medora locked before Lhotun", DF.quest_active?("mq_medora"), false)
    end

    def self.court_letters
      letter(:lhotun)
      letter(:morgiah)                               # castle hands out both at once
      check("Lhotun's letter received", MQ.past?(:lhotun_letter), true)
      check("Morgiah's letter received", MQ.past?(:morgiah_letter), true)
    end

    def self.lhotun
      talk(:lhotun, 0)                               # "I promise"
      check("Lhotun quest started", DF.quest_active?("mq_lhotun"), true)
      DF.quest_set_stage("mq_lhotun", 1)             # proof found in the Underking's crypt
      talk(:lhotun)
      check("Lhotun quest done", DF.quest_done?("mq_lhotun"), true)
      check("past Lhotun's revelation", MQ.past?(:lhotun_done), true)
    end

    def self.morgiah
      talk(:morgiah, 0)                              # "Yes"
      check("Morgiah quest started", DF.quest_active?("mq_morgiah"), true)
      DF.quest_set_stage("mq_morgiah", 1)            # letter delivered at Scourg Barrow
      talk(:morgiah)
      check("Morgiah quest done", DF.quest_done?("mq_morgiah"), true)
      check("reached :morgiah_done", MQ.stage, :morgiah_done)
    end

    def self.aubki_nulfaga
      talk(:aubki, 0)                                # "Yes", check on Nulfaga
      check("Nulfaga quest started", DF.quest_active?("mq_nulfaga"), true)
      talk(:nulfaga)                                 # at Shedungent: she is alive
      check("Nulfaga sighted (stage 1)", DF.quest_stage("mq_nulfaga"), 1)
      talk(:aubki)                                   # report back
      check("Aubki quest done", DF.quest_done?("mq_nulfaga"), true)
      check("reached :aubki_nulfaga", MQ.stage, :aubki_nulfaga)
    end

    def self.medora
      talk(:medora, 0)                               # "Yes", lift the curse
      check("Medora quest started", DF.quest_active?("mq_medora"), true)
      talk(:nulfaga)                                 # Nulfaga hands over the horn
      check("horn obtained (stage 1)", DF.quest_stage("mq_medora"), 1)
      talk(:medora)                                  # deliver the horn
      check("Medora quest done", DF.quest_done?("mq_medora"), true)
      check("reached :medora_horn", MQ.stage, :medora_horn)
    end

    def self.mynisera
      talk(:mynisera, 1)                             # decline Orsinium (Act 1 boundary)
      check("met Mynisera", MQ.past?(:mynisera_met), true)
      check("recover-letter not yet taken", DF.quest_active?("mq_recover_letter"), false)
    end

    def self.act1_finale
      check("Act 1 high-water at :mynisera_met", MQ.stage, :mynisera_met)
      check("stage variable mirror", $game_variables[MQ::VAR_STAGE], MQ::STAGE_INDEX[:mynisera_met])
      done = %w(mq_brisienna mq_lhotun mq_morgiah mq_nulfaga mq_medora)
      check("every Act 1 quest completed", done.all? { |k| DF.quest_done?(k) }, true)
    end

    #--- Act 2: the murder -----------------------------------------------------
    # Underking's agent: optional investigation that reveals Lysandus was slain
    # before Cryngaine.  Guard fix means it's startable even past its stage.
    def self.underking
      talk(:underking_agent, 0)                      # "I will help"
      check("Underking quest started", DF.quest_active?("mq_underking"), true)
      DF.quest_set_stage("mq_underking", 1)          # relic recovered at Castle Llugwych
      talk(:underking_agent)
      check("Underking quest done", DF.quest_done?("mq_underking"), true)
      check("learned the murder truth", MQ.past?(:underking_truth), true)
    end

    # Barenziah: optional errand that confirms Gortwog holds the lost letter.
    def self.barenziah
      talk(:barenziah, 0)                            # "Yes"
      check("Barenziah quest started", DF.quest_active?("mq_barenziah"), true)
      DF.quest_set_stage("mq_barenziah", 1)          # chapter recovered in Orsinium
      talk(:barenziah)
      check("Barenziah quest done", DF.quest_done?("mq_barenziah"), true)
    end

    # The spine: dust (Gortwog) -> month wait -> Medora -> Lysandus -> Woodborne.
    def self.dust_spine
      talk(:medora, 0)                               # post-horn: start the dust quest
      check("Dust quest started", DF.quest_active?("mq_dust"), true)
      talk(:gortwog)                                 # he reveals where the Dust is
      check("Dust located (stage 16)", MQ.past?(:dust_obtained), true)

      # Before the month is up, Medora stalls and hands over nothing.
      talk(:medora)
      check("dust not prepared early", MQ.past?(:dust_prepared), false)
      check("tomb quest not yet given", DF.quest_active?("mq_tomb"), false)

      DF.cal.advance(31 * 24 * 60)                   # a month passes
      talk(:medora)                                  # now she gives the Dust
      check("dust prepared after a month", MQ.past?(:dust_prepared), true)
      check("tomb quest given", DF.quest_active?("mq_tomb"), true)

      talk(:lysandus)                                # sprinkle dust at the true tomb
      check("spoke with Lysandus' ghost", MQ.past?(:lysandus_spoken), true)
      check("ghost named the murderer (mq_woodborne)", DF.quest_active?("mq_woodborne"), true)

      MQ.advance(:woodborne_dead)                    # the kill is the Woodborne Hall battle
    end

    def self.act2_finale
      check("Act 2 reaches :woodborne_dead", MQ.stage, :woodborne_dead)
      done = %w(mq_underking mq_barenziah mq_dust mq_tomb)
      check("every Act 2 quest resolved", done.all? { |k| DF.quest_done?(k) }, true)
    end

    #--- Act 3: the Totem ------------------------------------------------------
    def self.act3
      # Return to Mynisera and accept the letter-recovery errand this time.
      talk(:mynisera, 0)                             # "Yes", go to Orsinium
      check("recover-letter quest taken", DF.quest_active?("mq_recover_letter"), true)
      talk(:gortwog)                                 # he releases the letter (sets stage 1)
      talk(:mynisera)                                # report back
      check("Emperor's letter recovered", MQ.past?(:letter_recovered), true)

      talk(:brisienna_totem, 0)                      # "I'll do it"
      check("Totem quest started", DF.quest_active?("mq_totem"), true)
      check("reached :totem_quest", MQ.past?(:totem_quest), true)

      MQ.advance(:totem_obtained)                    # lifted from the Daggerfall treasury
      queue(0)                                       # give the Totem to the Emperor (Brisienna)
      ip.df_mq_totem_choice
      check("totem given to emperor", MQ.totem_holder, :emperor)
      check("reached :totem_choice", MQ.past?(:totem_choice), true)
      check("Totem quest done", DF.quest_done?("mq_totem"), true)

      talk(:nulfaga)                                 # she sends you to the Mantellan Crux
      check("mantella quest given", DF.quest_active?("mq_mantella"), true)
      check("reached :mantella_quest", MQ.past?(:mantella_quest), true)

      MQ.advance(:mantella_freed)                    # touched the Mantella in the Crux
      check("ending exists for the chosen holder",
            !DF::MQContent::ENDINGS[MQ.totem_holder].nil?, true)
      MQ.advance(:ending)                            # df_mq_ending plays it, then goes to title
    end

    def self.act3_finale
      check("arc reaches :ending", MQ.stage, :ending)
      check("every ending defined (7 holders)",
            MQ::TOTEM_HOLDERS.all? { |h| !DF::MQContent::ENDINGS[h].nil? }, true)
    end

    # All seven Totem recipients: drive df_mq_totem_choice's 3-page menu to each
    # one and confirm the choice records that holder, has a hand-over line, and
    # yields a well-formed [title, text] ending (what df_mq_ending plays).
    def self.endings
      picks = { :emperor => [0], :gortwog => [1], :akorithi => [2],
                :gothryd => [3, 0], :eadwyre => [3, 1], :mannimarco => [3, 2],
                :underking => [3, 3, 0] }
      MQ::TOTEM_HOLDERS.each do |h|
        MQ.data[:totem_holder] = nil
        queue(*picks[h])
        ip.df_mq_totem_choice
        check("menu selects #{h}", MQ.totem_holder, h)
        check("#{h} hand-over line exists", !DF::MQContent::TOTEM_RESPONSES[h].nil?, true)
        e = DF::MQContent::ENDINGS[h]
        ok = e.is_a?(Array) && e.size == 2 && !e[0].to_s.strip.empty? && !e[1].to_s.strip.empty?
        check("#{h} ending well-formed [title, text]", ok, true)
      end
    end

    def self.check(name, got, want)
      @lines << (got == want ? "mq ok: #{name}" :
                 "MQ FAIL: #{name}: got #{got.inspect}, want #{want.inspect}")
    end
  end
end
