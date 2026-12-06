#==============================================================================
# ** Main quest arc  (Daggerfalleru)
#------------------------------------------------------------------------------
#  Tracks overall progression through the Daggerfall main quest — from the
#  Privateer's Hold escape to the Numidium ending.  Individual steps use
#  the standard DF.quest_* API (journal, deadlines, rep).  This module adds:
#
#    DF::MainQuest.stage          current arc stage (symbol)
#    DF::MainQuest.advance(sym)   move to a new stage
#    DF::MainQuest.past?(sym)     true if the given stage has already been reached
#    DF::MainQuest.totem_holder   who the player gave the Totem to (nil until chosen)
#
#  Arc stages are defined in STAGES (linear for Acts 1–2, branching in Act 3).
#  Content (dialogue, quest params) lives in src/content/main_quest.rb.
#
#  Event use:
#    Script command:   DF::MainQuest.advance(:brisienna_met)
#    Conditional:      DF::MainQuest.past?(:brisienna_met)
#                      DF::MainQuest.stage == :totem_choice
#                      DF::MainQuest.totem_holder == :emperor
#    Switch mirror:    switch 21 = main quest active (at least :brisienna_letter)
#    Variable mirror:  variable 8 = numeric stage index (0-based, for event pages)
#
#  NPC talk helpers (called from events via script command):
#    df_mq_talk(:brisienna)       run the main-quest dialogue for that NPC
#    df_mq_letter(:lhotun)        deliver a main-quest letter
#    df_mq_totem_give(:emperor)   hand the Totem to a faction
#==============================================================================

module DF
  module MainQuest
    # Ordered arc stages.  The player progresses through these; some may be
    # reached in variable order (the three court quests in Act 1 can be done
    # in any sequence), but the arc only advances when all prereqs are met.
    #
    # The list is split into acts for readability.  :index is the stage's
    # position in STAGE_ORDER, used for the variable mirror and past?().
    STAGES = [
      # --- Prologue ---
      :start,                 #  0  new game
      :hold_escaped,          #  1  exited Privateer's Hold

      # --- Act 1: The Ghost of Lysandus ---
      :brisienna_letter,      #  2  received Lady Brisienna's letter
      :brisienna_met,         #  3  met Brisienna, learned the three powers
      :lhotun_letter,         #  4  received Prince Lhotun's letter
      :lhotun_done,           #  5  found the prince's brother's fate
      :morgiah_letter,        #  6  received Princess Morgiah's letter
      :morgiah_done,          #  7  delivered letter to Necromancers, learned Gortwog has the Emperor's letter
      :aubki_nulfaga,         #  8  checked on Nulfaga for Aubk-i
      :medora_horn,           #  9  brought the unicorn horn to Medora, lifted the curse
      :mynisera_met,          # 10  met Mynisera, learned the letter mix-up
      :mynisera_messenger,    # 11  found the Emperor's messenger, learned the truth

      # --- Act 2: The Murder ---
      :underking_quest,       # 12  did a job for the Underking's agents
      :underking_truth,       # 13  learned Lysandus was murdered before the battle
      :barenziah_quest,       # 14  retrieved Barenziah's biography chapter
      :akorithi_painting,     # 15  saw the painting showing Lysandus' murder
      :dust_obtained,         # 16  got the Dust of Restful Death from Gortwog
      :dust_prepared,         # 17  Medora prepared the dust (wait period)
      :lysandus_spoken,       # 18  used dust on the tomb, spoke to Lysandus' ghost
      :woodborne_dead,        # 19  killed or exposed Lord Woodborne

      # --- Act 3: The Totem ---
      :letter_recovered,      # 20  retrieved the Emperor's letter from Gortwog
      :totem_quest,           # 21  Brisienna asks for the Totem
      :totem_obtained,        # 22  retrieved Totem from Castle Daggerfall
      :totem_choice,          # 23  chose who gets the Totem
      :mantella_quest,        # 24  Nulfaga sends you to the Mantellan Crux
      :mantella_freed,        # 25  touched the Mantella
      :ending,                # 26  ending sequence
    ]

    STAGE_INDEX = {}
    STAGES.each_with_index { |s, i| STAGE_INDEX[s] = i }

    # The seven powers who can receive the Totem.
    TOTEM_HOLDERS = [
      :emperor,     # Lady Brisienna / the Empire
      :gortwog,     # Gortwog / Orsinium
      :akorithi,    # Queen Akorithi / Sentinel
      :gothryd,     # King Gothryd / Daggerfall
      :eadwyre,     # King Eadwyre / Wayrest
      :mannimarco,  # The King of Worms / Necromancers
      :underking,   # The Underking
    ]

    # Switch/variable mirrors (kept in docs/ids.md).
    SWITCH_ACTIVE = 21     # ON once the main quest is underway
    VAR_STAGE     = 8      # numeric stage index

    module_function

    def data;  $game_party.df_main_quest; end

    def stage
      (data[:stage] || :start).to_sym
    end

    def stage_index
      STAGE_INDEX[stage] || 0
    end

    def advance(new_stage)
      idx = STAGE_INDEX[new_stage.to_sym]
      return false unless idx && idx > stage_index
      data[:stage] = new_stage.to_sym
      sync
      true
    end

    def past?(check)
      ci = STAGE_INDEX[check.to_sym]
      ci && ci <= stage_index
    end

    def at?(check)
      stage == check.to_sym
    end

    def totem_holder
      data[:totem_holder]
    end

    def give_totem(holder)
      return false unless TOTEM_HOLDERS.include?(holder.to_sym)
      data[:totem_holder] = holder.to_sym
      true
    end

    # Letters the player has received (tracked to avoid re-delivery).
    def letter_received?(key)
      (data[:letters] ||= []).include?(key.to_s)
    end

    def receive_letter(key)
      (data[:letters] ||= []) << key.to_s unless letter_received?(key)
    end

    def sync
      return unless $game_switches && $game_variables
      $game_switches[SWITCH_ACTIVE] = stage_index >= 2
      $game_variables[VAR_STAGE] = stage_index
    end
  end
end

class Game_Party
  def df_main_quest; @df_main_quest ||= {}; end
end

module DataManager
  class << self
    alias df_mq_setup_new_game setup_new_game
    def setup_new_game
      df_mq_setup_new_game
      DF::MainQuest.sync
    end
  end
end

#==============================================================================
# ** Event helpers — called from map events via Script command
#==============================================================================
class Game_Interpreter
  # Run the main-quest dialogue for a named NPC.
  # Content is defined in src/content/main_quest.rb.
  def df_mq_talk(npc_key)
    block = DF::MQContent.talk(npc_key.to_sym)
    return df_say("(df_mq_talk: no content for #{npc_key})") unless block
    instance_exec(&block)
  end

  # Deliver a main-quest letter — shows the letter text, marks it received.
  def df_mq_letter(letter_key)
    return if DF::MainQuest.letter_received?(letter_key)
    letter = DF::MQContent::LETTERS[letter_key.to_sym]
    return df_say("(df_mq_letter: unknown letter #{letter_key})") unless letter
    DF::MainQuest.receive_letter(letter_key)
    df_say(letter[:delivery])
    df_say(letter[:text])
    DF::MainQuest.advance(letter[:advance]) if letter[:advance]
  end

  # Hand the Totem to a faction.  Called from the Totem choice scene or event.
  def df_mq_totem_give(holder)
    return df_say("(invalid totem holder)") unless DF::MainQuest.give_totem(holder)
    response = DF::MQContent::TOTEM_RESPONSES[holder.to_sym]
    df_say(response) if response
    DF::MainQuest.advance(:totem_choice)
  end

  # Present the totem choice to the player (two pages of choices, 7 factions).
  def df_mq_totem_choice
    holders = [
      [:emperor,    "The Emperor (Brisienna)"],
      [:gortwog,    "Gortwog (Orsinium)"],
      [:akorithi,   "Queen Akorithi (Sentinel)"],
      [:gothryd,    "King Gothryd (Daggerfall)"],
      [:eadwyre,    "King Eadwyre (Wayrest)"],
      [:mannimarco, "Mannimarco (Necromancers)"],
      [:underking,  "The Underking"],
    ]
    chosen = nil
    loop do
      page1 = holders[0, 3].map { |h| h[1] } + ["More..."]
      pick1 = df_choose("Who will you give the Totem to?", page1)
      if pick1 < 3
        chosen = holders[pick1]
      else
        page2 = holders[3, 3].map { |h| h[1] } + ["More..."]
        pick2 = df_choose("Who will you give the Totem to?", page2)
        if pick2 < 3
          chosen = holders[3 + pick2]
        else
          page3 = [holders[6][1], "Back..."]
          pick3 = df_choose("Who will you give the Totem to?", page3)
          chosen = holders[6] if pick3 == 0
        end
      end
      break if chosen
    end
    df_say("You present the Totem of Tiber Septim to\n#{chosen[1]}.")
    df_mq_totem_give(chosen[0])
    DF.quest_done("mq_totem",
                  "I gave the Totem to #{chosen[1]}. " \
                  "Now I must find the Mantella.")
  end

  # Play the ending sequence based on the totem holder.
  def df_mq_ending
    holder = DF::MainQuest.totem_holder
    ending = DF::MQContent::ENDINGS[holder]
    unless ending
      df_say("(df_mq_ending: no ending for #{holder})")
      return
    end
    title, text = ending
    DF::MainQuest.advance(:ending)
    RPG::BGM.stop
    RPG::BGS.stop
    Audio.se_play("Audio/SE/Flash2", 100, 80)
    df_say(text)
    df_say("THE END\n\nEnding: #{title}")
    SceneManager.goto(Scene_Title)
  end
end
