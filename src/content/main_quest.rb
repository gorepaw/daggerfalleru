#==============================================================================
# ** Main quest content  (Daggerfalleru)
#------------------------------------------------------------------------------
#  Dialogue, quest parameters, letters and NPC talk blocks for the main quest.
#  Adapted from Daggerfall's S0000xxx.QRC quest files and FACTION.TXT.
#
#  This file defines DATA only.  The state machine is systems/main_quest.rb;
#  map events call df_mq_talk(:npc), df_mq_letter(:key), etc.
#
#  Adaptation notes (JRPG demake vs. original Daggerfall):
#   - Locations are condensed: one region instead of the whole Iliac Bay.
#     Castle Daggerfall, Castle Wayrest, Castle Sentinel, Orsinium,
#     Shedungent, Direnni Tower, Scourg Barrow, Woodborne Hall, the
#     Underking's Cairn and the Mantellan Crux are hand-built dungeons/maps.
#   - Fetch-quest padding (Elysana's trap, the robe, the painting) is trimmed
#     or folded into other quests.  The core mystery and all 7 endings remain.
#   - Dialogue is rewritten but keeps the original's tone and plot beats.
#     Direct quotes from the QRC files appear where they fit.
#==============================================================================

module DF
  module MQContent

    #--------------------------------------------------------------------------
    # Key NPCs — name, title, faction id (from df_factions.rb)
    #--------------------------------------------------------------------------
    NPCS = {
      :brisienna  => { :name => "Lady Brisienna",    :title => "Agent of the Blades" },
      :lhotun     => { :name => "Prince Lhotun",     :title => "Prince of Sentinel",        :faction => 472 },
      :morgiah    => { :name => "Princess Morgiah",   :title => "Princess of Wayrest",        :faction => 358 },
      :aubki      => { :name => "Queen Aubk-i",      :title => "Queen of Daggerfall",        :faction => 410 },
      :mynisera   => { :name => "Mynisera",           :title => "Dowager Queen of Daggerfall" },
      :nulfaga    => { :name => "Nulfaga",            :title => "Witch of Shedungent" },
      :medora     => { :name => "Medora Direnni",     :title => "Sorceress of Balfiera" },
      :gortwog    => { :name => "Gortwog",            :title => "Warlord of Orsinium",       :faction => 851 },
      :barenziah  => { :name => "Queen Barenziah",    :title => "Queen of Wayrest",           :faction => 357 },
      :akorithi   => { :name => "Queen Akorithi",     :title => "Queen of Sentinel",          :faction => 471 },
      :gothryd    => { :name => "King Gothryd",       :title => "King of Daggerfall",         :faction => 409 },
      :eadwyre    => { :name => "King Eadwyre",       :title => "King of Wayrest",            :faction => 357 },
      :woodborne  => { :name => "Lord Woodborne",     :title => "Noble of Wayrest" },
      :mannimarco => { :name => "Mannimarco",         :title => "King of Worms" },
      :underking  => { :name => "The Underking",      :title => "Lord of the Cairn" },
      :lysandus   => { :name => "King Lysandus",      :title => "Ghost of Daggerfall" },
    }

    #--------------------------------------------------------------------------
    # Letters — delivered by df_mq_letter(:key).  :delivery is the flavour
    # text before the letter opens; :text is the letter body; :advance moves
    # the arc forward.
    #--------------------------------------------------------------------------
    LETTERS = {
      :brisienna => {
        :delivery => "A young page smiles in recognition and hands you\n" \
                     "a letter addressed to you. To all of your questions,\n" \
                     "he merely responds with a blank look and a smile.",
        :text =>
          "Dear friend,\n\n" \
          "I am Lady Brisienna of the Blades.  I have been\n" \
          "expecting your arrival in the Iliac Bay and am\n" \
          "pleased you survived the shipwreck.  I have\n" \
          "information that will help you in the Emperor's\n" \
          "errand.  Meet me at the Gothway Garden inn at\n" \
          "your earliest convenience.\n\n" \
          "-- Lady Brisienna",
        :advance => :brisienna_letter,
      },

      :lhotun => {
        :delivery => "A thin, rail of a woman steps forward and hands\n" \
                     "you a note.  She turns aside all your questions\n" \
                     "with a gaunt, expressionless face.",
        :text =>
          "Dear friend,\n\n" \
          "You do not know me but I know you.  I know that\n" \
          "you were shipwrecked.  I know that you are trying\n" \
          "to lay the ghost of King Lysandus to rest.\n" \
          "Should you come visit me, I might be able to\n" \
          "shed some light upon recent events.\n\n" \
          "Prince Lhotun,\n" \
          "Castle Sentinel",
        :advance => :lhotun_letter,
      },

      :morgiah => {
        :delivery => "A letter is pressed into your hand.  You spin\n" \
                     "to see who gave it to you.  You catch a glimpse\n" \
                     "of livery that vanishes into the crowd.",
        :text =>
          "Dear friend,\n\n" \
          "My eyes and ears abroad say that you are\n" \
          "interested in the fate of a certain letter.\n" \
          "Any emperor should not be so careless, nor\n" \
          "should a queen.  You really should come visit\n" \
          "me in Castle Wayrest.  I have some most\n" \
          "interesting tidbits that I am sure you would\n" \
          "enjoy hearing.\n\n" \
          "-- Morgiah\n" \
          "Princess of Wayrest",
        :advance => :morgiah_letter,
      },

      :aubki => {
        :delivery => "A stalwart young woman wearing the livery of\n" \
                     "Daggerfall presents you with a letter.",
        :text =>
          "Dear friend,\n\n" \
          "I need your assistance.  My husband's\n" \
          "grandmother, Nulfaga, is rumored to be in very\n" \
          "frail health.  She has locked herself in\n" \
          "Shedungent and experiments with no regard for\n" \
          "her safety.  I would know of her condition.\n" \
          "Please visit me at Castle Daggerfall.\n\n" \
          "Aubk-i, Queen of Daggerfall",
        :advance => nil, # doesn't advance the arc, it's a side-step
      },

      :totem_emperor => {
        :delivery => "A page dressed in the livery of Sentinel hands\n" \
                     "you a letter, and silently walks away.",
        :text =>
          "You are on a quest to retrieve the Totem of\n" \
          "Tiber Septim.  Bring the Totem to me and I\n" \
          "will pay you 100,000 gold pieces.  Neither\n" \
          "Wayrest nor Daggerfall are loyal to the throne.\n" \
          "I am the only regent who can be trusted.\n\n" \
          "Akorithi, Queen of Sentinel",
        :advance => nil,
      },

      :totem_gortwog => {
        :delivery => "A heavily cloaked figure shuffles toward you.\n" \
                     "A gnarled green hand shoots forth with a letter.",
        :text =>
          "I aspire to raise my race from the mire.  To\n" \
          "do this I must have the Totem of Tiber Septim.\n" \
          "I swear by my crown and by my heirs I shall\n" \
          "not attempt to hold sway beyond the borders\n" \
          "of Orsinium.  My goal is not to conquer\n" \
          "Tamriel, but to create the orcish homeland.\n\n" \
          "-- Gortwog, Warlord and King",
        :advance => nil,
      },

      :totem_mannimarco => {
        :delivery => "A hand grips your wrist from behind.  A skeletal\n" \
                     "hand stuffs a letter into your pack.",
        :text =>
          "All of mortal stature are filled with pride\n" \
          "and greed.  To give the Totem to any of them\n" \
          "is to let loose mortal vanity upon this world.\n" \
          "I have no earthly desires.  Only one such as\n" \
          "I can wield the Totem safely.  Bring me the\n" \
          "Totem and I will safeguard the world.\n\n" \
          "Lord of the Necromancers,\n" \
          "King of the Worms",
        :advance => nil,
      },

      :totem_underking => {
        :delivery => "A letter floats through the air toward you.\n" \
                     "Strangely, nobody else seems to notice it.",
        :text =>
          "Centuries ago, Tiber Septim forged an empire\n" \
          "with great Numidium.  The secret of its power\n" \
          "is the Mantella.  It is my heart.  It is my\n" \
          "Totem.  It belongs to me, and to none other.\n\n" \
          "I have won and lost an empire.  I have no\n" \
          "desire to tamper further with mortal affairs.\n\n" \
          "The Underking",
        :advance => nil,
      },
    }

    #--------------------------------------------------------------------------
    # Quest definitions — started at specific story beats.
    # Format matches DF.quest_start options.
    #--------------------------------------------------------------------------
    QUESTS = {
      :mq_brisienna => {
        :title  => "The Emperor's Agent",
        :giver  => "Lady Brisienna",
        :text   => "Lady Brisienna of the Blades has asked to meet " \
                   "me at the Gothway Garden inn.  She has information " \
                   "about the Emperor's errand.",
      },

      :mq_lhotun => {
        :title  => "The Lost Prince",
        :giver  => "Prince Lhotun",
        :text   => "Prince Lhotun of Sentinel has asked me to investigate " \
                   "the death of his older brother.  He was supposedly " \
                   "kidnapped by the Underking years ago.",
        :days   => 60,
      },

      :mq_morgiah => {
        :title  => "Morgiah's Bargain",
        :giver  => "Princess Morgiah",
        :text   => "Princess Morgiah of Wayrest has asked me to deliver " \
                   "a letter to the Necromancers of Scourg Barrow in " \
                   "the Dragontail Mountains.  She wants a reply back " \
                   "within a month.",
        :days   => 30,
      },

      :mq_nulfaga => {
        :title  => "The Mad Witch",
        :giver  => "Queen Aubk-i",
        :text   => "Queen Aubk-i of Daggerfall has asked me to check " \
                   "on the condition of Nulfaga at her castle, " \
                   "Shedungent in the Wrothgarian Mountains.",
        :days   => 45,
      },

      :mq_medora => {
        :title  => "Medora's Freedom",
        :giver  => "Medora Direnni",
        :text   => "Medora, the former court sorceress of Daggerfall, " \
                   "has asked me to retrieve the horn of a Great Unicorn " \
                   "from Nulfaga's castle Shedungent to lift the curse " \
                   "on Direnni Tower.",
        :days   => 45,
      },

      :mq_mynisera => {
        :title  => "The Emperor's Letter",
        :giver  => "Mynisera",
        :text   => "Mynisera, Queen Mother of Daggerfall, has asked me " \
                   "to investigate why a letter from the Emperor addressed " \
                   "to her ended up in the hands of Queen Aubk-i.",
        :days   => 60,
      },

      :mq_underking => {
        :title  => "The Underking's Request",
        :giver  => "Agent of the Underking",
        :text   => "An agent of the Underking has asked me to retrieve " \
                   "a cursed item from Castle Llugwych before the " \
                   "Necromancers can use it against the Blades.",
        :days   => 45,
      },

      :mq_barenziah => {
        :title  => "The Real Barenziah",
        :giver  => "Queen Barenziah",
        :text   => "Queen Barenziah has hired me to find a chapter of " \
                   "a libelous book about her.  She believes it to be " \
                   "in the dungeons of Orsinium.",
        :days   => 45,
      },

      :mq_dust => {
        :title  => "Dust of Restful Death",
        :giver  => "Medora Direnni",
        :text   => "Medora came to me in a vision.  She told me that " \
                   "Lysandus' ghost could be soothed with a powder " \
                   "called the Dust of Restful Death, now held by " \
                   "Gortwog in Orsinium.",
      },

      :mq_tomb => {
        :title  => "Lysandus' Revelation",
        :giver  => "Medora Direnni",
        :text   => "Medora has given me the Dust of Restful Death.  " \
                   "I must find Lysandus' true tomb and use the dust " \
                   "on his remains to speak with his ghost.",
      },

      :mq_woodborne => {
        :title  => "Lysandus' Revenge",
        :giver  => "King Lysandus",
        :text   => "Lysandus' ghost told me that Lord Woodborne of " \
                   "Wayrest murdered him.  Only Woodborne's death or " \
                   "public humiliation will lay the ghost to rest.",
      },

      :mq_recover_letter => {
        :title  => "The Emperor's Lost Letter",
        :giver  => "Mynisera",
        :text   => "Mynisera has asked me to retrieve the Emperor's " \
                   "stolen letter from Gortwog in Orsinium.  She has " \
                   "given me a diplomatic letter to present to him.",
        :days   => 45,
      },

      :mq_totem => {
        :title  => "The Totem of Tiber Septim",
        :giver  => "Lady Brisienna",
        :text   => "Lady Brisienna has asked me to retrieve the Totem " \
                   "of Tiber Septim from Castle Daggerfall's treasury.  " \
                   "Whoever holds the Totem controls great Numidium.",
      },

      :mq_totem_choice => {
        :title  => "Who Gets the Totem?",
        :text   => "The Totem of Tiber Septim has spoken to me.  Only " \
                   "those of royal blood may wield it.  I have one " \
                   "year and one day to decide who shall be its master.",
      },

      :mq_mantella => {
        :title  => "Journey to Aetherius",
        :giver  => "Nulfaga",
        :text   => "Nulfaga has sent me to the Mantellan Crux to free " \
                   "the Mantella, the heart of great Numidium.",
      },
    }

    #--------------------------------------------------------------------------
    # Talk blocks — called by df_mq_talk(:key).  Each is a Proc executed in
    # the Game_Interpreter context (so df_say, df_choose, etc. work).
    # They check the arc stage and run the appropriate dialogue.
    #--------------------------------------------------------------------------
    TALKS = {}

    # --- Lady Brisienna (inn meeting) ---
    TALKS[:brisienna] = Proc.new {
      mq = DF::MainQuest
      if mq.past?(:brisienna_met)
        df_say("Be careful out there.  The powers of the Iliac\n" \
               "Bay have eyes everywhere.")
      elsif mq.past?(:brisienna_letter)
        df_say("Thank the Nine you made it.  Please, sit.\n" \
               "The Emperor sent you to investigate the shade of\n" \
               "King Lysandus.  His spirit has been haunting the\n" \
               "streets of Daggerfall, and it is no mere rumor.")
        df_say("There is also the matter of a letter Uriel Septim\n" \
               "sent to the Queen of Daggerfall.  It never arrived.\n" \
               "If you can learn what happened to it, the Emperor\n" \
               "would be most appreciative.")
        df_say("The three major powers of the Iliac Bay are\n" \
               "Daggerfall, Wayrest, and Sentinel.  If you are\n" \
               "to investigate the mystery of Lysandus' ghost,\n" \
               "start by speaking with their royal families.")
        DF.quest_start("mq_brisienna", "The Emperor's Agent",
                       :text => "I met with Lady Brisienna.  She told me the " \
                                "three major powers of the Iliac Bay are " \
                                "Daggerfall, Wayrest, and Sentinel.  I should " \
                                "speak with their royal families.")
        DF.quest_done("mq_brisienna", "Lady Brisienna briefed me on the situation.")
        mq.advance(:brisienna_met)
      else
        df_say("Excuse me, have we met?  I'm waiting for someone.")
      end
    }

    # --- Prince Lhotun (Castle Sentinel) ---
    TALKS[:lhotun] = Proc.new {
      mq = DF::MainQuest
      if DF.quest_done?("mq_lhotun")
        df_say("I'm still shaken from reading my brother's\n" \
               "journal.  But thank you.  Just knowing what\n" \
               "happened eases my heart.")
      elsif mq.past?(:lhotun_letter)
        stage = DF.quest_stage("mq_lhotun")
        if stage == 0
          df_say("Welcome to Sentinel.  I guess you must have\n" \
                 "received my letter.  I know some things about\n" \
                 "Lysandus and why he might be haunting Daggerfall,\n" \
                 "but before I tell you, you have to promise to\n" \
                 "do something for me first.")
          pick = df_choose("Is that all right?", ["I promise", "I cannot"])
          if pick == 0
            df_say("You will?  Thank the gods.  You see, I used\n" \
                   "to have an older brother, ten years older\n" \
                   "than me.  Whenever I ask what happened to him,\n" \
                   "I'm told a different story.  Some say he got\n" \
                   "sick and died, some say he was kidnapped by the\n" \
                   "Underking.  I want to know the truth.")
            df_say("If you can find some proof of what really happened\n" \
                   "to him, I'll tell you all I know about King\n" \
                   "Lysandus.  There is a crypt — once the\n" \
                   "Underking's — east of here.  Start there.")
            DF.quest_start("mq_lhotun", "The Lost Prince",
                           :giver => "Prince Lhotun", :days => 60,
                           :text => "Prince Lhotun has asked me to investigate " \
                                    "the death of his brother.  I should search " \
                                    "the Underking's old crypt east of Sentinel.")
          else
            df_say("I thought you were a hero.  I guess I was wrong.")
          end
        elsif stage >= 1
          df_say("This is what I most feared.  Poor brother.")
          df_say("As I promised, here is what I know.  Lysandus was\n" \
                 "in love with his court sorceress, a noblewoman\n" \
                 "named Medora Direnni, and during the war with\n" \
                 "Sentinel, Queen Mynisera found out.  She banished\n" \
                 "Medora from the court.")
          df_say("I don't know where Medora went, but she has an\n" \
                 "enormous castle on the Isle of Balfiera.  But I\n" \
                 "heard there is some curse on her, and she can\n" \
                 "never leave.  I hope that helps you.")
          DF.quest_done("mq_lhotun",
                        "Prince Lhotun told me about Medora Direnni, " \
                        "Lysandus' lover, cursed in Direnni Tower on Balfiera.")
          mq.advance(:lhotun_done)
        end
      else
        df_say("Greetings, traveler.  Perhaps we'll have business\n" \
               "someday.  Come back if you receive word from me.")
      end
    }

    # --- Princess Morgiah (Castle Wayrest) ---
    TALKS[:morgiah] = Proc.new {
      mq = DF::MainQuest
      if DF.quest_done?("mq_morgiah")
        df_say("Enjoy the engagement party, darling.  I'll be\n" \
               "queen of Firsthold before long.")
      elsif mq.past?(:morgiah_letter)
        stage = DF.quest_stage("mq_morgiah")
        if stage == 0
          df_say("You're trying to track down that letter of the\n" \
                 "Emperor's, yes?  There are very few scandals in\n" \
                 "the Bay of which I am totally ignorant.  I could\n" \
                 "give you some information, but nothing is without\n" \
                 "a price.")
          pick = df_choose("Will you do me a favor?", ["Yes", "No"])
          if pick == 0
            df_say("Do not ask questions — take this letter to the\n" \
                   "Necromancers' crypt, Scourg Barrow in the\n" \
                   "Dragontail Mountains.  They will not be\n" \
                   "expecting you and will not wait for\n" \
                   "introductions.  Deliver the letter and bring\n" \
                   "me a response within a month.")
            DF.quest_start("mq_morgiah", "Morgiah's Bargain",
                           :giver => "Princess Morgiah", :days => 30,
                           :text => "Princess Morgiah has asked me to deliver " \
                                    "a letter to the Necromancers of Scourg " \
                                    "Barrow.  I must bring a reply within a month.")
          else
            df_say("Pity.  I will find someone else to help me.\n" \
                   "But who will you find to help you, I wonder?")
          end
        elsif stage >= 1
          df_say("It's done!  I'll be queen of Firsthold!  Now,\n" \
                 "as I promised — the letter you seek is in the\n" \
                 "hands of Gortwog, the Warlord of the Orcs.  He\n" \
                 "bought it from the Thieves Guild of Daggerfall\n" \
                 "after one of their number stole it from\n" \
                 "Queen Aubk-i.")
          df_say("If you really want to find this letter, you\n" \
                 "should get in good with Mynisera, the former\n" \
                 "Queen of Daggerfall.  I wouldn't approach her\n" \
                 "directly.  Start with someone of lower station.")
          DF.quest_done("mq_morgiah",
                        "Morgiah told me Gortwog has the Emperor's letter.  " \
                        "I should approach Mynisera to get it back.")
          mq.advance(:morgiah_done)
        end
      else
        df_say("How could we crown the brother of a manipulative\n" \
               "witch like me?  Come back when you have business.")
      end
    }

    # --- Queen Aubk-i (Castle Daggerfall) ---
    TALKS[:aubki] = Proc.new {
      mq = DF::MainQuest
      if DF.quest_done?("mq_nulfaga")
        df_say("Thank you again for that dangerous trip to\n" \
               "Shedungent.  Nulfaga is dear to me.")
      elsif mq.past?(:brisienna_met)
        stage = DF.quest_stage("mq_nulfaga")
        if !DF.quest_active?("mq_nulfaga")
          df_say("My husband's poor grandmother, Nulfaga, is\n" \
                 "rumored to be in very frail health.  She has\n" \
                 "locked herself in her castle in the Wrothgarian\n" \
                 "Mountains.  I would know of her condition.")
          pick = df_choose("Will you check on Nulfaga for me?", ["Yes", "No"])
          if pick == 0
            df_say("The name of her castle is Shedungent.  If she\n" \
                   "is insane, it may be a very dangerous place\n" \
                   "indeed.  Be very careful.")
            DF.quest_start("mq_nulfaga", "The Mad Witch",
                           :giver => "Queen Aubk-i", :days => 45,
                           :text => "Queen Aubk-i has asked me to check on " \
                                    "Nulfaga at her castle Shedungent in the " \
                                    "Wrothgarian Mountains.")
          else
            df_say("A common enough response.  But very\n" \
                   "disappointing nevertheless.")
          end
        elsif stage >= 1
          df_say("I confess I doubted I would ever see you again.\n" \
                 "Your news that Nulfaga is still among the living\n" \
                 "does my heart much good.")
          $game_party.gain_gold(200)
          df_say("Take 200 gold for your trouble.")
          DF.quest_done("mq_nulfaga",
                        "Queen Aubk-i thanked me for checking on Nulfaga.")
          mq.advance(:aubki_nulfaga)
        else
          df_say("Until you have spoken with Nulfaga, I am not\n" \
                 "interested in conversation.")
        end
      else
        df_say("Welcome to Castle Daggerfall, traveler.")
      end
    }

    # --- Nulfaga (Shedungent) ---
    TALKS[:nulfaga] = Proc.new {
      mq = DF::MainQuest
      if mq.past?(:mantella_quest)
        df_say("Your work is not yet done.  Go to the Mantellan\n" \
               "Crux and touch the Mantella.  Merely touch it\n" \
               "and it is freed.")
      elsif mq.past?(:totem_choice)
        df_say("I see that the Totem has found its way into the\n" \
               "hands of someone with royal blood.  I think it\n" \
               "is time you paid me another visit.")
        # The seven holders riddle from the game files
        df_say("Only Crowned Heads will hold the Totem True.\n" \
               "First is One Who Killed But Did Not Kill Another.\n" \
               "Second is One Who Is Two, Devoured By Its Young.\n" \
               "Third is One Who Made One Slave and Many Free.\n" \
               "Fourth and Fifth are Two Who Compete for Mud.\n" \
               "Sixth is One Who Brings a Home to the Homeless.\n" \
               "Seventh is One Who Lords All But Does Not Lord.")
        df_say("I send you now to the Mantellan Crux, the\n" \
               "safeguarded prison of the Mantella.  Look for a\n" \
               "green jewel of unusual size.  Merely touch it\n" \
               "and it is freed.")
        DF.quest_start("mq_mantella", "Journey to Aetherius",
                       :giver => "Nulfaga",
                       :text => "Nulfaga has sent me to the Mantellan Crux " \
                                "to find the Mantella and touch it.")
        mq.advance(:mantella_quest)
      elsif DF.quest_active?("mq_nulfaga")
        # Mad Nulfaga — her ramblings from the QRC files
        lines = [
          "United thoughts and counsels, equal hope\n" \
          "and hazard in the once glorious enterprise\n" \
          "joined with me once, now misery hath joined\n" \
          "in equal ruin!  Oh, my child, why wouldst\n" \
          "thou not listen!",
          "My boy!  My boy is dead and let Tamriel\n" \
          "tremble until he and I findeth peace denied.",
          "How came Lysandus by his death?  In a mist,\n" \
          "I know not how.  I cannot sleep; my pillow\n" \
          "is stuffed with a litter of porcupines.",
        ]
        df_say(lines[rand(lines.size)])
        DF.quest_set_stage("mq_nulfaga", 1) if DF.quest_stage("mq_nulfaga") == 0
      elsif DF.quest_active?("mq_medora")
        # If Medora's quest is active, Nulfaga gives the horn
        if DF.quest_stage("mq_medora") == 0
          df_say("Of course I will give Medora the horn of the\n" \
                 "Great Unicorn.  She was a favorite of my\n" \
                 "beloved Lysandus after all.")
          DF.quest_set_stage("mq_medora", 1)
          DF.quest_note("mq_medora", "Nulfaga gave me the unicorn horn.")
        else
          df_say("Take the horn to Medora.  She needs it more\n" \
                 "than I do.")
        end
      else
        df_say("I search the afterworld, the underworld, and\n" \
               "the world-between and nowhere do I find the\n" \
               "lightness of my son.")
      end
    }

    # --- Medora Direnni (Direnni Tower) ---
    TALKS[:medora] = Proc.new {
      mq = DF::MainQuest
      # The dust takes about a month to prepare; advance once that time has
      # passed (Gortwog stamped the ready day when he revealed its location).
      if mq.past?(:dust_obtained) && !mq.past?(:dust_prepared) &&
         DF.cal.day_count >= (mq.data[:dust_ready_day] || 0)
        mq.advance(:dust_prepared)
      end
      if mq.past?(:dust_prepared)
        df_say("The powder is ready.  All you need to do is\n" \
               "sprinkle it on his true corpse.  It will not\n" \
               "put his shade to rest, but will soothe it enough\n" \
               "to allow you to speak with him.")
        df_say("I do not know where he was buried.  I do know\n" \
               "that it is not on the field of Cryngaine where\n" \
               "they erected that monument to him.")
        df_say("If you do speak to him... could you tell him\n" \
               "I still love him?")
        unless DF.quest_active?("mq_tomb") || DF.quest_done?("mq_tomb")
          DF.quest_done("mq_dust") if DF.quest_active?("mq_dust")
          DF.quest_start("mq_tomb", "Lysandus' Revelation",
                         :giver => "Medora Direnni",
                         :text => "Medora has given me the Dust of Restful " \
                                  "Death.  I need to find Lysandus' true " \
                                  "tomb and use it.")
        end
      elsif mq.past?(:dust_obtained)
        left = (mq.data[:dust_ready_day] || 0) - DF.cal.day_count
        df_say("The powder is not ready yet.  Preparing it\n" \
               "properly takes about a month.  Come back in\n" \
               "roughly #{left} more day#{left == 1 ? '' : 's'}.")
      elsif mq.past?(:medora_horn)
        # After horn delivered, Medora tells you about the Dust
        if !DF.quest_active?("mq_dust")
          df_say("I have discovered a powder that will soothe the\n" \
                 "ghost of my beloved Lysandus.  However, it is\n" \
                 "in the hands of Gortwog, Warlord of the Orcs,\n" \
                 "in his steel citadel of Orsinium.")
          df_say("Go to him and see if there is anything that can\n" \
                 "be done to persuade him to give it to you.")
          DF.quest_start("mq_dust", "Dust of Restful Death",
                         :giver => "Medora Direnni",
                         :text => "Medora has told me the Dust of Restful " \
                                  "Death is held by Gortwog in Orsinium.  " \
                                  "I must persuade him to give it to me.")
        else
          df_say("Have you been to Orsinium yet?  Gortwog holds\n" \
                 "the Dust.  He will bargain, but he is not\n" \
                 "unreasonable.")
        end
      elsif mq.past?(:lhotun_done)
        # First meeting — ask for the horn
        if !DF.quest_active?("mq_medora")
          df_say("Greetings.  I am Medora Direnni, former\n" \
                 "sorceress to the court of Daggerfall.  I wish\n" \
                 "to help you exorcise the spirit of King\n" \
                 "Lysandus, but I can do little in my present\n" \
                 "circumstances.")
          pick = df_choose("Will you help me lift the curse on this tower?",
                           ["Yes", "No"])
          if pick == 0
            df_say("I need a certain rare item, the horn of a\n" \
                   "Great Unicorn.  Nulfaga, the mother of Lysandus,\n" \
                   "is a renowned mystic, but grief may have turned\n" \
                   "her mad.  Search her castle Shedungent for the\n" \
                   "horn and bring it back to me.")
            DF.quest_start("mq_medora", "Medora's Freedom",
                           :giver => "Medora Direnni", :days => 45,
                           :text => "Medora has asked me to retrieve the horn " \
                                    "of a Great Unicorn from Shedungent.")
          else
            df_say("You refuse someone very much in need of your\n" \
                   "help.  I hope your conscience gives you peace.")
          end
        elsif DF.quest_stage("mq_medora") >= 1
          df_say("You have succeeded in a most dangerous\n" \
                 "enterprise.  By bringing the horn to me, you\n" \
                 "have helped me lift the curse.  Many more\n" \
                 "trials await you.")
          $game_party.gain_gold(300)
          df_say("Take 300 gold as your reward.")
          DF.quest_done("mq_medora",
                        "Medora has lifted the curse on Direnni Tower.")
          mq.advance(:medora_horn)
        else
          df_say("Without that horn, I cannot help you at all.")
        end
      else
        df_say("The tower is sealed by a terrible curse.\n" \
               "I cannot leave, and few can enter.")
      end
    }

    # --- Mynisera (Castle Daggerfall, private quarters) ---
    TALKS[:mynisera] = Proc.new {
      mq = DF::MainQuest
      if mq.past?(:letter_recovered)
        df_say("The letter is dangerous.  Gortwog undoubtedly\n" \
               "sold copies to everyone from Wayrest to the\n" \
               "Underking.  Just remember, the only safe master\n" \
               "of the Totem is the Emperor.")
      elsif mq.past?(:morgiah_done)
        # After Morgiah reveals Gortwog has the letter
        if !DF.quest_active?("mq_recover_letter") && !mq.past?(:letter_recovered)
          if !mq.past?(:mynisera_met)
            df_say("I am Mynisera, Queen Mother.  I can tell you\n" \
                   "that Aubk-i never delivered the Emperor's letter\n" \
                   "to me.  The letter was addressed to the Queen of\n" \
                   "Daggerfall — when it was sent, I was queen.\n" \
                   "By the time it arrived, Lysandus was dead and\n" \
                   "Aubk-i was queen.")
            mq.advance(:mynisera_met)
          end
          df_say("So Morgiah says Gortwog has the Emperor's letter.\n" \
                 "Very interesting.  I think I have a way to get\n" \
                 "Gortwog to turn it over.")
          pick = df_choose("Will you go to Orsinium to retrieve it?",
                           ["Yes", "No"])
          if pick == 0
            df_say("Gortwog wants very badly to be recognized by\n" \
                   "the Empire.  Present this letter to him.\n" \
                   "Hopefully it will persuade him to cooperate.")
            DF.quest_start("mq_recover_letter", "The Emperor's Lost Letter",
                           :giver => "Mynisera", :days => 45,
                           :text => "Mynisera has asked me to retrieve the " \
                                    "stolen Emperor's letter from Gortwog " \
                                    "in Orsinium.  I carry her diplomatic letter.")
          else
            df_say("You are obviously not as loyal to the Empire\n" \
                   "as I thought.  Be gone.")
          end
        elsif DF.quest_active?("mq_recover_letter") && DF.quest_stage("mq_recover_letter") >= 1
          df_say("Ah!  Now it makes sense.  Uriel Septim addressed\n" \
                 "the message to the Queen of Daggerfall.  We must\n" \
                 "find out what was in that letter.")
          df_say("The letter reveals the Totem of Tiber Septim has\n" \
                 "been found.  It is in the hands of Lord Woodborne,\n" \
                 "a minor lord of Wayrest.  The Emperor asks that\n" \
                 "it be turned over to his agent, Lady Brisienna.")
          DF.quest_done("mq_recover_letter",
                        "The Emperor's letter reveals the Totem of Tiber " \
                        "Septim has been found.")
          mq.advance(:letter_recovered)
        else
          df_say("Have you recovered the letter from Gortwog yet?")
        end
      elsif mq.past?(:brisienna_met)
        df_say("Welcome to Castle Daggerfall.  I am Mynisera,\n" \
               "the Queen Mother.  Come back when you have\n" \
               "learned more about the Emperor's letter.")
      end
    }

    # --- Gortwog (Orsinium) ---
    TALKS[:gortwog] = Proc.new {
      mq = DF::MainQuest
      if DF.quest_active?("mq_recover_letter")
        if DF.quest_stage("mq_recover_letter") == 0
          df_say("So, Mynisera seeks to sweet talk me.  Bah!\n" \
                 "Her letter is of no value to me anymore.  She\n" \
                 "may have it.  However, my people may not be so\n" \
                 "lenient toward a wanderer in Orsinium.")
          df_say("If you can survive my realm and find the letter,\n" \
                 "you may take it back to her.  I will also\n" \
                 "consider you a worthy ally.")
          DF.quest_set_stage("mq_recover_letter", 1)
          DF.quest_note("mq_recover_letter",
                        "Gortwog agreed to release the letter.  I must " \
                        "find it somewhere in Orsinium.")
        else
          df_say("Find the letter in my halls, if you can.  I\n" \
                 "have already agreed to give it up.")
        end
      elsif DF.quest_active?("mq_dust")
        if DF.quest_stage("mq_dust") == 0
          df_say("So Medora wants the Dust of Restful Death.\n" \
                 "Only because I respect the memory of King\n" \
                 "Lysandus will I do this.")
          df_say("The Dust can be found in a crypt on the Isle of\n" \
                 "Balfiera.  Tell Medora that the price is her\n" \
                 "support of my claim to the heart.  She'll know\n" \
                 "what it means.")
          DF.quest_set_stage("mq_dust", 1)
          DF.quest_note("mq_dust",
                        "Gortwog says the Dust is in a crypt on Balfiera.  " \
                        "His price: Medora must support his claim.")
          mq.advance(:dust_obtained)
          # Medora needs about a month to prepare the dust (see her talk).
          mq.data[:dust_ready_day] = DF.cal.day_count + 30
        else
          df_say("I told you where the Dust is.  Balfiera.  Now\n" \
                 "go, before my warriors lose their patience.")
        end
      else
        df_say("I am Gortwog, King of the Orcs and Lord of\n" \
               "Orsinium.  State your business quickly.")
      end
    }

    # --- Lord Woodborne (Woodborne Hall / confrontation) ---
    TALKS[:woodborne] = Proc.new {
      mq = DF::MainQuest
      if mq.past?(:lysandus_spoken) && !mq.past?(:woodborne_dead)
        df_say("You!  You're that troublemaker.  You have been\n" \
               "a thorn in my side for a long time now.  A wiser\n" \
               "soul would have let sleeping kings lie.")
        df_say("Yes, I killed King Lysandus.  And now it will\n" \
               "be a pleasure to slay you.  En garde!")
        # The event should start a battle here.  After winning:
        # DF::MainQuest.advance(:woodborne_dead)
      else
        df_say("Lord Woodborne regards you with suspicion.")
      end
    }

    # --- Lysandus' Ghost (at his true tomb, after using Dust) ---
    TALKS[:lysandus] = Proc.new {
      mq = DF::MainQuest
      if mq.past?(:lysandus_spoken)
        df_say("The ghostly figure of Lysandus stares at you\n" \
               "with hollow eyes, then fades.")
      elsif DF.quest_active?("mq_tomb")
        df_say("The dust settles on the ancient remains.  A\n" \
               "spectral figure rises — the shade of King\n" \
               "Lysandus himself.")
        df_say("\"WOODBORNE...\"")
        df_say("The ghost speaks one name, and the word echoes\n" \
               "through the crypt like a death knell.  Lord\n" \
               "Woodborne of Wayrest — he is the one who\n" \
               "murdered the king.")
        df_say("\"AVENGE ME...\"")
        DF.quest_done("mq_tomb",
                      "Lysandus' ghost named Lord Woodborne as his " \
                      "murderer.  Only Woodborne's death will lay " \
                      "the ghost to rest.")
        DF.quest_start("mq_woodborne", "Lysandus' Revenge",
                       :giver => "King Lysandus",
                       :text => "Lysandus' ghost named Lord Woodborne of " \
                                "Wayrest as his murderer.  I must confront " \
                                "Woodborne to put Lysandus' spirit to rest.")
        mq.advance(:lysandus_spoken)
      end
    }

    # --- Lady Brisienna (Totem quest, later meeting) ---
    TALKS[:brisienna_totem] = Proc.new {
      mq = DF::MainQuest
      if mq.past?(:totem_obtained)
        df_say("You have the Totem?  The Emperor will be most\n" \
               "grateful.  Bring it to me and the Empire will\n" \
               "control great Numidium through the Totem.")
      elsif mq.past?(:letter_recovered)
        if !DF.quest_active?("mq_totem")
          df_say("I'm glad you could meet me here.  The Blades\n" \
                 "and your Emperor need you again.  The Totem of\n" \
                 "Tiber Septim has been found.")
          df_say("For a brief time Lord Woodborne of Wayrest had\n" \
                 "it.  The Blades mounted an assault on Woodborne\n" \
                 "Hall to retrieve it, but the Totem was gone.")
          df_say("I have reason to believe that Gothryd has the\n" \
                 "Totem.  Would you go into Castle Daggerfall and\n" \
                 "retrieve the Totem of Tiber Septim?")
          pick = df_choose(nil, ["I'll do it", "I cannot"])
          if pick == 0
            df_say("I knew I could count on you.  The Totem is\n" \
                   "most likely in the Daggerfall treasury.  Should\n" \
                   "you succeed, the Emperor has instructed me to\n" \
                   "reward you with an artifact of great renown.")
            DF.quest_start("mq_totem", "The Totem of Tiber Septim",
                           :giver => "Lady Brisienna",
                           :text => "Lady Brisienna has asked me to retrieve " \
                                    "the Totem from Castle Daggerfall's treasury.")
            mq.advance(:totem_quest)
          else
            df_say("These are dark times indeed.  If Gothryd\n" \
                   "gets the Mantella as well, Tamriel will be\n" \
                   "thrown into civil war.")
          end
        end
      end
    }

    # --- The Underking's Agent ---
    TALKS[:underking_agent] = Proc.new {
      mq = DF::MainQuest
      if DF.quest_done?("mq_underking")
        df_say("The Underking has kept his part of the bargain.\n" \
               "You have earned his gratitude.")
      elsif mq.past?(:brisienna_met)
        stage = DF.quest_stage("mq_underking")
        if !DF.quest_active?("mq_underking")
          df_say("My name is not important.  Are you perhaps able\n" \
                 "to help the Underking in an endeavor against the\n" \
                 "Necromancers?  We will reward you liberally.")
          pick = df_choose(nil, ["I will help", "No"])
          if pick == 0
            df_say("The Necromancers have stolen an item of ours\n" \
                   "and cursed it.  We want you to retrieve it\n" \
                   "from Castle Llugwych before it can be used\n" \
                   "against the Blades.")
            DF.quest_start("mq_underking", "The Underking's Request",
                           :giver => "Agent of the Underking", :days => 45,
                           :text => "An agent of the Underking has asked me " \
                                    "to retrieve a cursed relic from Castle " \
                                    "Llugwych.")
            mq.advance(:underking_quest)
          else
            df_say("No.  I see.  Very well.")
          end
        elsif DF.quest_active?("mq_underking") && stage >= 1
          df_say("Well done.  Let me remove the curse from this\n" \
                 "item... there.  It is now safe and yours to keep.")
          df_say("Not even death can hide a true descendant of\n" \
                 "Tiber Septim from the Underking.  King Lysandus\n" \
                 "did not die in the battle of Cryngaine.  He was\n" \
                 "slain by treachery before it.")
          df_say("The monument to him in Hammerfell is an empty\n" \
                 "tomb.  His remains were secretly taken to an\n" \
                 "ancient tomb, which I will now reveal to you.")
          DF.quest_done("mq_underking",
                        "The Underking's agent told me Lysandus was " \
                        "murdered before the battle of Cryngaine.  His " \
                        "true tomb is not at the monument.")
          mq.advance(:underking_truth)
        end
      end
    }

    # --- Queen Barenziah (Castle Wayrest) ---
    TALKS[:barenziah] = Proc.new {
      mq = DF::MainQuest
      if DF.quest_done?("mq_barenziah")
        df_say("Thank Boethiah you found it.  Here is your pay.\n" \
               "You may not know this, but Gortwog holds the\n" \
               "Emperor's letter AND is contending for the Totem\n" \
               "of Tiber Septim.")
      elsif mq.past?(:brisienna_met)
        stage = DF.quest_stage("mq_barenziah")
        if !DF.quest_active?("mq_barenziah")
          df_say("Thank you for responding to my letter.  A\n" \
                 "sensitive situation is brewing.  Some years ago,\n" \
                 "a disgruntled scribe wrote a biography of me\n" \
                 "which my worst enemy would call defamatory.")
          df_say("A chapter of that book has been purchased by\n" \
                 "the orcs of Orsinium.  I need it removed from\n" \
                 "their stronghold before they publish it.")
          pick = df_choose("Will you retrieve it for me?", ["Yes", "No"])
          if pick == 0
            $game_party.gain_gold(500)
            df_say("I am glad to hear it.  Here is 500 gold in\n" \
                   "advance.  Time is of the essence.")
            DF.quest_start("mq_barenziah", "The Real Barenziah",
                           :giver => "Queen Barenziah", :days => 45,
                           :text => "Queen Barenziah has hired me to find a " \
                                    "chapter of her libelous biography, " \
                                    "believed to be in Orsinium.")
          else
            df_say("That is a pity indeed.")
          end
        elsif DF.quest_active?("mq_barenziah") && stage >= 1
          $game_party.gain_gold(500)
          df_say("Very well done.  Here is the rest of your pay.\n" \
                 "You should know — Gortwog holds that letter\n" \
                 "the Emperor lost some months ago, and he is\n" \
                 "also contending for the Totem of Tiber Septim.")
          DF.quest_done("mq_barenziah",
                        "Barenziah confirmed Gortwog has the Emperor's " \
                        "letter and is seeking the Totem.")
          mq.advance(:barenziah_quest)
        end
      end
    }

    # --- Mannimarco, King of Worms (Scourg Barrow) ---
    TALKS[:mannimarco] = Proc.new {
      mq = DF::MainQuest
      if mq.past?(:totem_choice) && mq.totem_holder == :mannimarco
        df_say("The Totem!  At last it is within my grasp.  You\n" \
               "have done well.  I shall remember this when I\n" \
               "have transformed.  Search now for the Mantella.")
      else
        df_say("I am glad you could visit.  I have been\n" \
               "watching your progress with great interest.\n" \
               "Should you ever come into possession of an\n" \
               "artifact of power, do remember who your friends\n" \
               "are.")
      end
    }

    #--------------------------------------------------------------------------
    # Totem responses — what each faction leader says when given the Totem.
    # From S0000008.QRC.
    #--------------------------------------------------------------------------
    TOTEM_RESPONSES = {
      :emperor =>
        "Your Emperor will be most grateful.  The Totem\n" \
        "could have started a civil war in the wrong hands.\n" \
        "Now you must away to Nulfaga.  She holds the key\n" \
        "to the Mantella.",

      :gortwog =>
        "A nation of Orcs is within my grasp.  You have\n" \
        "given my people a chance at freedom.  Should you\n" \
        "ever recover the Mantella itself, I shall reward\n" \
        "you thrice over for it.",

      :akorithi =>
        "The Totem of Tiber Septim!  It is a priceless\n" \
        "artifact.  I shall guard it well and keep the\n" \
        "rebellious powers of Daggerfall and Wayrest in\n" \
        "check.  You must keep your keen eyes open for\n" \
        "the Mantella.",

      :gothryd =>
        "I see you have come to your senses.  I shall\n" \
        "reward you.  Here, take 10,000 gold pieces for\n" \
        "your loyalty.  Deliver the Mantella to me, and\n" \
        "my trust in you will be fully restored.",

      :eadwyre =>
        "My ears have picked up rumors of this wondrous\n" \
        "artifact for years.  I will match or exceed any\n" \
        "price the others might offer.  Never forget your\n" \
        "real friends.",

      :mannimarco =>
        "The Totem!  At last it is within my grasp.  You\n" \
        "have done well.  I shall remember this when I\n" \
        "have transformed.  Search now for the Mantella.",

      :underking =>
        "The Underking will be most pleased.  He has\n" \
        "searched many lifetimes for this lost item.\n" \
        "Should you ever locate the Mantella, the\n" \
        "Underking would be most appreciative.",
    }

    #--------------------------------------------------------------------------
    # Ending text — shown after the Mantella is freed, based on totem_holder.
    # Adapted from the original ending cinematics / S0000016.QRC.
    #--------------------------------------------------------------------------
    ENDINGS = {
      :emperor =>
        ["The Emperor's Triumph",
         "With the Mantella freed, the Totem activates the\n" \
         "great Numidium.  Under the Emperor's command, the\n" \
         "colossus marches through the Iliac Bay, crushing\n" \
         "the petty squabbles of the provincial kings.\n\n" \
         "The Empire's hold on the west is restored.  The\n" \
         "ghost of Lysandus rests at last, and you are\n" \
         "hailed as a hero of the Empire."],

      :gortwog =>
        ["The Orcish Homeland",
         "Gortwog uses the Numidium to force the Empire to\n" \
         "recognize Orsinium as a sovereign state.  For the\n" \
         "first time in history, the orcs have a homeland\n" \
         "where they are not hunted.\n\n" \
         "The ghost of Lysandus rests at last, and you are\n" \
         "remembered as the one who brought peace to a\n" \
         "people who knew only war."],

      :akorithi =>
        ["Sentinel Ascendant",
         "Queen Akorithi commands the Numidium and brings\n" \
         "the other kingdoms of the Iliac Bay to heel.\n" \
         "Sentinel becomes the dominant power in the west,\n" \
         "rivaling even the Imperial City.\n\n" \
         "The ghost of Lysandus rests at last, and you have\n" \
         "earned the eternal gratitude of the Redguard throne."],

      :gothryd =>
        ["Daggerfall Resurgent",
         "King Gothryd uses the Numidium to expand Daggerfall's\n" \
         "borders, absorbing Wayrest and threatening Sentinel.\n" \
         "The kingdom of Lysandus rises again, greater than\n" \
         "before — though at a terrible cost.\n\n" \
         "The ghost of Lysandus rests at last, but you wonder\n" \
         "if his son's ambition is any better than Woodborne's."],

      :eadwyre =>
        ["Wayrest Triumphant",
         "King Eadwyre, with Queen Barenziah at his side,\n" \
         "uses the Numidium to cement Wayrest's dominance\n" \
         "over the Iliac Bay.  The other kingdoms bow before\n" \
         "the combined might of Breton and Dunmer cunning.\n\n" \
         "The ghost of Lysandus rests at last, and you are\n" \
         "rewarded handsomely — though the dark elves rarely\n" \
         "give gifts without strings."],

      :mannimarco =>
        ["The Worm's Apotheosis",
         "Mannimarco uses the Mantella to achieve what no\n" \
         "mortal necromancer ever has — he ascends to\n" \
         "godhood, becoming the God of Worms.  The Numidium,\n" \
         "without a master, falls silent.\n\n" \
         "The ghost of Lysandus rests at last, but a new\n" \
         "power has entered the pantheon.  The world trembles\n" \
         "at what this means for the living and the dead."],

      :underking =>
        ["The Underking's Peace",
         "The Underking reclaims his heart — the Mantella.\n" \
         "With it restored, the great lich Zurin Arctus\n" \
         "finally dies, as he has wished to for centuries.\n" \
         "The Numidium, robbed of its power source, crumbles\n" \
         "to dust.  No mortal hand will ever wield it again.\n\n" \
         "The ghost of Lysandus rests at last, and you have\n" \
         "given peace to two restless spirits — a king and\n" \
         "the most ancient lich the world has ever known."],
    }

    #--------------------------------------------------------------------------
    # Talk dispatch — called by df_mq_talk(key)
    #--------------------------------------------------------------------------
    def self.talk(key)
      TALKS[key.to_sym]
    end
  end
end
