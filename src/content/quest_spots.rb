#==============================================================================
# ** Quest generator content  (Daggerfalleru)
#------------------------------------------------------------------------------
#  Guilds, places, quest spots and templates for systems/quest_gen.rb.
#  tools/data/make_quest_spots.rb places the spot events from these same
#  entries: rerun it after editing a spot, and after rerunning any dungeon or
#  town generator (those rebuild their maps without the spot events).
#
#  Place keys:  :key, :map (map name), :name (shown to the player),
#               :ow (overworld event name; nil = next to the guild's town),
#               :tier (offered from guild rank tier - 2 up), :spots
#  Spot keys:   :key, :kind, :switch (docs/ids.md), :event_name, :at (hint;
#               the tool picks the nearest free floor tile)
#               :slay    :target, :troop, :char, :index, :wander
#               :rescue  :char, :index (the captive)
#               :deliver :char, :index (the contact)
#               :fetch   (a chest)
#               :escort  :target (the person's name/role), :char, :index. They
#                        join as a follower; the guild hall is the drop-off.
#==============================================================================

DF::QuestGen.guild(41, :master => "Guildmaster Brannoc Hale", :ow => "OW: Gothway Garden")
DF::QuestGen.guild(40, :master => "Magister Vanicia Dulin", :ow => "OW: Daggerfall City")
DF::QuestGen.guild(42, :master => "Guildmistress Nadiza", :ow => "OW: Sentinel City")
DF::QuestGen.guild(410, :master => "Knight Commander Volkan", :ow => "OW: Sentinel City")
DF::QuestGen.guild(108, :master => "the Speaker", :ow => "OW: Wayrest City")
DF::QuestGen.guild(409, :master => "Knight Commander Elspeth", :ow => "OW: Wayrest City")
DF::QuestGen.guild(368, :master => "Knight Commander Dorian", :ow => "OW: Daggerfall City")

# --- Places near Gothway ------------------------------------------------------

DF::QuestGen.place(
  :key => "privateers_hold", :map => "Privateer's Hold", :name => "Privateer's Hold",
  :ow => nil, :tier => 1,
  :spots => [
    { :key => "ph_qspot_1", :kind => :slay, :switch => 404, :event_name => "QS: Hold vermin",
      :at => [28, 18], :target => "rats", :troop => "PH: Rat", :char => "Monster3", :index => 4, :wander => true },
    { :key => "ph_qspot_2", :kind => :slay, :switch => 405, :event_name => "QS: Hold bat",
      :at => [14, 38], :target => "a giant bat", :troop => "PH: Giant Bat", :char => "Monster3", :index => 0, :wander => true },
    { :key => "ph_qspot_3", :kind => :fetch, :switch => 408, :event_name => "QS: Hold cache",
      :at => [22, 30] },
  ])

DF::QuestGen.place(
  :key => "barrowmere_crypt", :map => "Barrowmere Crypt", :name => "Barrowmere Crypt",
  :ow => nil, :tier => 1,
  :spots => [
    { :key => "bm_qspot_1", :kind => :slay, :switch => 406, :event_name => "QS: Crypt skeleton",
      :at => [12, 8], :target => "a skeletal warrior", :troop => "BM: Skeletal Warrior", :char => "Monster4", :index => 2, :wander => true },
    { :key => "bm_qspot_2", :kind => :slay, :switch => 407, :event_name => "QS: Crypt undead",
      :at => [8, 5], :target => "a zombie", :troop => "BM: Zombie", :char => "Monster4", :index => 0 },
    { :key => "bm_qspot_3", :kind => :rescue, :switch => 409, :event_name => "QS: Crypt captive",
      :at => [15, 6], :char => "People2", :index => 2 },
    { :key => "bm_qspot_4", :kind => :escort, :switch => 425, :event_name => "QS: Crypt stranded",
      :at => [10, 10], :target => "Brother Fenwick", :char => "People1", :index => 0 },
  ])

# --- Places further out (walked on the overworld) -------------------------------

DF::QuestGen.place(
  :key => "shedungent", :map => "Shedungent", :name => "Shedungent",
  :ow => "OW: Shedungent", :tier => 2,
  :spots => [
    { :key => "sh_qspot_1", :kind => :slay, :switch => 410, :event_name => "QS: Shedungent imp",
      :at => [6, 5], :target => "an imp", :troop => "SH: Imp", :char => "Monster2", :index => 0, :wander => true },
    { :key => "sh_qspot_2", :kind => :fetch, :switch => 411, :event_name => "QS: Shedungent cache",
      :at => [20, 5] },
    { :key => "sh_qspot_3", :kind => :rescue, :switch => 412, :event_name => "QS: Shedungent captive",
      :at => [18, 9], :char => "People3", :index => 1 },
    { :key => "sh_qspot_4", :kind => :escort, :switch => 426, :event_name => "QS: Shedungent lost",
      :at => [14, 7], :target => "the scout Deral", :char => "People2", :index => 1 },
  ])

DF::QuestGen.place(
  :key => "underking_crypt", :map => "Underking's Crypt", :name => "Underking's Crypt",
  :ow => "OW: Underking's Crypt", :tier => 3,
  :spots => [
    { :key => "uc_qspot_1", :kind => :slay, :switch => 413, :event_name => "QS: Crypt warrior",
      :at => [5, 5], :target => "a skeletal warrior", :troop => "UC: Skeletal Warrior", :char => "Monster4", :index => 2, :wander => true },
    { :key => "uc_qspot_2", :kind => :fetch, :switch => 414, :event_name => "QS: Crypt cache",
      :at => [17, 5] },
  ])

DF::QuestGen.place(
  :key => "direnni_tower", :map => "Direnni Tower", :name => "Direnni Tower",
  :ow => "OW: Direnni Tower", :tier => 3,
  :spots => [
    { :key => "dt_qspot_1", :kind => :slay, :switch => 415, :event_name => "QS: Tower spider",
      :at => [5, 6], :target => "a giant spider", :troop => "DT: Spider", :char => "Monster2", :index => 4, :wander => true },
    { :key => "dt_qspot_2", :kind => :rescue, :switch => 416, :event_name => "QS: Tower captive",
      :at => [15, 6], :char => "People1", :index => 5 },
  ])

DF::QuestGen.place(
  :key => "castle_llugwych", :map => "Castle Llugwych", :name => "Castle Llugwych",
  :ow => "OW: Castle Llugwych", :tier => 4,
  :spots => [
    { :key => "cl_qspot_1", :kind => :slay, :switch => 417, :event_name => "QS: Llugwych wraith",
      :at => [8, 5], :target => "a wraith", :troop => "CL: Wraith", :char => "Monster4", :index => 4, :wander => true },
    { :key => "cl_qspot_2", :kind => :fetch, :switch => 418, :event_name => "QS: Llugwych cache",
      :at => [20, 12] },
    { :key => "cl_qspot_3", :kind => :rescue, :switch => 419, :event_name => "QS: Llugwych captive",
      :at => [12, 14], :char => "People2", :index => 6 },
    { :key => "cl_qspot_4", :kind => :escort, :switch => 427, :event_name => "QS: Llugwych noble",
      :at => [14, 8], :target => "Lady Isabeth", :char => "People2", :index => 4 },
  ])

DF::QuestGen.place(
  :key => "scourg_barrow", :map => "Scourg Barrow", :name => "Scourg Barrow",
  :ow => "OW: Scourg Barrow", :tier => 4,
  :spots => [
    { :key => "sb_qspot_1", :kind => :slay, :switch => 420, :event_name => "QS: Barrow warrior",
      :at => [8, 13], :target => "a skeletal warrior", :troop => "SB: Skeletal Warrior", :char => "Monster4", :index => 2, :wander => true },
    { :key => "sb_qspot_2", :kind => :fetch, :switch => 421, :event_name => "QS: Barrow cache",
      :at => [20, 13] },
  ])

# --- Towns: courier contacts in the inns ---------------------------------------

[["daggerfall", "Daggerfall Inn", "Daggerfall", "OW: Daggerfall City", 422],
 ["sentinel",   "Sentinel Inn",   "Sentinel",   "OW: Sentinel City",   423],
 ["wayrest",    "Wayrest Inn",    "Wayrest",    "OW: Wayrest City",    424]].each do |key, map, name, ow, sw|
  DF::QuestGen.place(
    :key => "#{key}_inn", :map => map, :name => name, :ow => ow, :tier => 1,
    :spots => [
      { :key => "#{key}_contact", :kind => :deliver, :switch => sw, :event_name => "QS: Guild contact",
        :at => [5, 5], :char => "People3", :index => 3 },
    ])
end

# --- Templates (Fighters Guild) -------------------------------------------------
# Text fields take {place} {target} {Target} {days} {gold}; posts also {header}.
# Keep each message line under about 44 characters.

DF::QuestGen.template(
  :kind => :slay, :min_rank => 0, :guilds => [41],
  :titles   => ["Trouble in {place}", "Creature in {place}", "Clear {place}"],
  :post_headers => ["WORK AVAILABLE.", "GUILD BUSINESS."],
  :post     => ["{header} {Target}", "reported in {place}.", "{days} days. {gold} gold."],
  :journal  => "A creature has been reported in {place}. Find and kill {target}, then report to the guildmaster.",
  :cleared  => "Target dealt with. Report to the guildmaster.",
  :reports  => [
    ["Clean work. The guild's name stays solid", "around here because of jobs like this.", "Here's your pay."],
    ["One less thing for the locals to worry", "about. You've earned this."],
    ["Heard you handled it. Quick and quiet,", "the way we like it. Take your gold."],
  ],
  :gold_base => 40, :gold_rank => 20, :done_rep => 4, :fail_rep => -2)

DF::QuestGen.template(
  :kind => :slay, :min_rank => 1, :guilds => [41],
  :titles   => ["Hunt in {place}", "Dangerous Beast in {place}"],
  :post_headers => ["JOURNEYMEN AND ABOVE.", "ARMED RESPONSE."],
  :post     => ["{header} {Target}", "reported in {place}.", "{days} days. {gold} gold."],
  :journal  => "Something dangerous has taken up residence in {place}. Clear out {target} and report to the guildmaster.",
  :cleared  => "Target eliminated. Report to the guildmaster.",
  :reports  => [
    ["Journeyman's work, that. Nasty piece of", "business from what I hear. Well done."],
    ["The area's clear, that's what the reports", "say. Here's your payment."],
  ],
  :gold_base => 80, :gold_rank => 30, :done_rep => 6, :fail_rep => -3)

DF::QuestGen.template(
  :kind => :fetch, :min_rank => 0, :guilds => [41],
  :titles   => ["Stolen Goods", "Lost Property in {place}", "Recovery Job"],
  :post_headers => ["RECOVERY.", "RETURN OF GOODS."],
  :targets  => ["a strongbox of temple tithes", "a merchant's stolen ledger",
                "a crate of dwarven tools", "a widow's family silver"],
  :post     => ["{header} Wanted back:", "{target},", "hidden in {place}.", "{days} days. {gold} gold."],
  :journal  => "Thieves hid {target} in {place}. Recover it and bring it to the guildmaster.",
  :cleared  => "I have {target}. Bring it to the guildmaster.",
  :spot_lines => [["You force the lid open.", "Inside: {target}."],
                  ["Under a rotten tarp you find", "{target}."]],
  :reports  => [
    ["That's the one. The owner will be glad,", "and gladder still to pay us. Your share."],
    ["Good. No questions about how you got it,", "and none from me either. Here."],
  ],
  :gold_base => 50, :gold_rank => 20, :done_rep => 4, :fail_rep => -2)

DF::QuestGen.template(
  :kind => :rescue, :min_rank => 0, :guilds => [41],
  :titles   => ["Rescue in {place}", "Missing Person"],
  :post_headers => ["MISSING.", "RESCUE WANTED."],
  :targets  => ["Edwen Corlis, a merchant", "Sister Aldine of Arkay",
                "young Tomas Ostler", "Gaerhan, a caravan guard"],
  :post     => ["{header} Held captive:", "{target},", "in {place}.", "{days} days. {gold} gold."],
  :journal  => "{Target} is being held in {place}. Find and free them, then report to the guildmaster.",
  :cleared  => "{Target} is free. Report to the guildmaster.",
  :spot_lines => [["\"Thank the Eight! I'd given up hope.\"", "They slip away toward the road."],
                  ["\"The guild sent you? Bless them.\"", "You cut the ropes. They run for it."]],
  :reports  => [
    ["They made it home. The family paid up,", "and they paid well. Your cut."],
    ["Alive and in one piece. That's the job", "done right. Here's your gold."],
  ],
  :gold_base => 70, :gold_rank => 25, :done_rep => 6, :fail_rep => -3)

DF::QuestGen.template(
  :kind => :deliver, :min_rank => 0, :guilds => [41],
  :titles   => ["Courier to {place}", "Parcel for {place}"],
  :post_headers => ["COURIER WANTED.", "DELIVERY."],
  :post     => ["{header}", "Sealed parcel for our contact", "at the inn in {place}.", "{days} days. {gold} gold."],
  :journal  => "Carry the guild's sealed parcel to its contact at the inn in {place}, then report back to the guildmaster.",
  :cleared  => "Parcel delivered. Report to the guildmaster.",
  :spot_lines => [["\"From Gothway? Good. I'll take that.\"", "The contact pockets the parcel."],
                  ["\"You're late. Never mind. Hand it here.\"", "The parcel disappears under a cloak."]],
  :reports  => [
    ["Our contact sent word it arrived. Seal", "unbroken, too. Here's your fee."],
    ["Delivered and no trouble on the road.", "That's what we pay for. Take it."],
  ],
  :gold_base => 30, :gold_rank => 15, :done_rep => 3, :fail_rep => -2)

DF::QuestGen.template(
  :kind => :escort, :min_rank => 0, :guilds => [41],
  :titles   => ["Escort from {place}", "Safe Passage from {place}"],
  :post_headers => ["ESCORT WANTED.", "PROTECTION DETAIL."],
  :post     => ["{header} Bring {target}", "safely out of {place}", "to the guild hall.", "{days} days. {gold} gold."],
  :journal  => "{Target} is stranded in {place}. Reach them, then escort them in person back to the guild hall. Report to the guildmaster.",
  :cleared  => "{Target} is with you. Get them safely to the guild hall.",
  :spot_lines => [["\"You came for me? Thank the Eight.\"", "{Target} falls in behind you."],
                  ["\"Stay close. Don't let them take me.\"", "{Target} follows you out."]],
  :reports  => [
    ["Delivered to our door, safe and whole.", "The family will pay — and so will I. Here."],
    ["In one piece and grateful. That's an", "escort done right. Your gold."],
  ],
  :gold_base => 60, :gold_rank => 25, :done_rep => 6, :fail_rep => -3)

# --- Templates (Mages Guild, faction 40) ---------------------------------------

DF::QuestGen.template(
  :kind => :slay, :min_rank => 0, :guilds => [40],
  :titles   => ["Banishing in {place}", "Unnatural Thing in {place}"],
  :post_headers => ["ARCANE MATTER.", "FOR THE GUILD."],
  :post     => ["{header} {Target}", "stirs in {place}.", "Put it down. {days} days. {gold} gold."],
  :journal  => "The Guild wants {target} in {place} destroyed before it draws more magicka. Report to the Magister.",
  :cleared  => "The thing is unmade. Report to the Magister.",
  :reports  => [
    ["The resonance has stopped. Clean work —", "the Guild notices such things. Your pay."],
    ["Unmade, and no leakage. Precisely done.", "Here is your fee."],
  ],
  :gold_base => 55, :gold_rank => 25, :done_rep => 5, :fail_rep => -2)

DF::QuestGen.template(
  :kind => :fetch, :min_rank => 0, :guilds => [40],
  :titles   => ["Recover a Relic", "Arcane Property in {place}"],
  :post_headers => ["RECOVERY.", "FOR THE ARCHIVE."],
  :targets  => ["a stolen spell focus", "a warded reliquary",
                "a Mysticism codex page", "an enchanted lens"],
  :post     => ["{header} {target}", "was lost in {place}.", "Bring it back. {days} days. {gold} gold."],
  :journal  => "Retrieve {target} from {place} and bring it to the Magister at the Mages Guild.",
  :cleared  => "I have {target}. Bring it to the Magister.",
  :spot_lines => [["The wards gutter as you lift it free:", "{target}."],
                  ["It hums faintly in your hands:", "{target}."]],
  :reports  => [
    ["The Archive thanks you. These things are", "safer with us than in a ruin. Your fee."],
    ["Intact, and still charged. Good. Here is", "what we promised."],
  ],
  :gold_base => 55, :gold_rank => 20, :done_rep => 5, :fail_rep => -2)

DF::QuestGen.template(
  :kind => :deliver, :min_rank => 0, :guilds => [40],
  :titles   => ["Sealed Writ to {place}", "Guild Dispatch: {place}"],
  :post_headers => ["COURIER (SEALED).", "GUILD DISPATCH."],
  :post     => ["{header}", "Warded writ for our colleague", "at the inn in {place}.", "{days} days. {gold} gold."],
  :journal  => "Carry the Guild's warded writ to our colleague at the inn in {place}, then report to the Magister.",
  :cleared  => "Writ delivered. Report to the Magister.",
  :spot_lines => [["\"The Guild's seal. Good.\" They break the", "ward with a word and read."],
                  ["\"From the Magister? At last.\" The writ", "vanishes into a robe."]],
  :reports  => [
    ["Word came back by sending-stone: delivered,", "seal intact. Efficient. Your fee."],
    ["Our colleague confirms receipt. The Guild", "pays its couriers well. Take it."],
  ],
  :gold_base => 35, :gold_rank => 15, :done_rep => 3, :fail_rep => -2)

# --- Templates (Thieves Guild, faction 42) -------------------------------------

DF::QuestGen.template(
  :kind => :slay, :min_rank => 0, :guilds => [42],
  :titles   => ["Loose Ends in {place}", "A Quiet Problem in {place}"],
  :post_headers => ["DISCREET WORK.", "NO QUESTIONS."],
  :post     => ["{header} {Target}", "in {place} is bad for business.", "Settle it. {days} days. {gold} gold."],
  :journal  => "The Guild wants {target} in {place} dealt with — quietly. Report back to the Guildmistress.",
  :cleared  => "Done and quiet. Report to the Guildmistress.",
  :reports  => [
    ["No noise, no witnesses. The Guild likes", "that. Your cut."],
    ["Clean as a picked pocket. Here — and keep", "your mouth shut."],
  ],
  :gold_base => 50, :gold_rank => 20, :done_rep => 5, :fail_rep => -3)

DF::QuestGen.template(
  :kind => :fetch, :min_rank => 0, :guilds => [42],
  :titles   => ["A Lift in {place}", "Light Fingers in {place}"],
  :post_headers => ["ACQUISITION.", "FOR THE GUILD."],
  :targets  => ["a merchant's strongbox", "a jeweled reliquary",
                "a noble's signet", "a sealed ledger of debts"],
  :post     => ["{header} {target}", "is waiting in {place}.", "Lift it. {days} days. {gold} gold."],
  :journal  => "Lift {target} from {place} and bring it to the Guildmistress.",
  :cleared  => "I have {target}. Get it to the Guildmistress.",
  :spot_lines => [["It slips free into your hands:", "{target}."],
                  ["No one saw. You pocket it away:", "{target}."]],
  :reports  => [
    ["Fenced before morning. The Guild pays its", "quick hands. Here."],
    ["Worth more than they'll ever admit. Your", "share."],
  ],
  :gold_base => 50, :gold_rank => 20, :done_rep => 5, :fail_rep => -2)

DF::QuestGen.template(
  :kind => :deliver, :min_rank => 0, :guilds => [42],
  :titles   => ["A Package for {place}", "Discreet Delivery: {place}"],
  :post_headers => ["COURIER (NO QUESTIONS).", "DELIVERY."],
  :post     => ["{header}", "A wrapped parcel for a friend", "at the inn in {place}.", "{days} days. {gold} gold."],
  :journal  => "Carry the Guild's parcel to our contact at the inn in {place}, then report to the Guildmistress.",
  :cleared  => "Parcel delivered. Report to the Guildmistress.",
  :spot_lines => [["\"From Nadiza? Good.\" The parcel vanishes", "under a cloak."],
                  ["They take it without a word and nod once."]],
  :reports  => [
    ["Our friend got it, seal unbroken. Reliable", "work pays. Your fee."],
    ["No trouble on the road, no trouble after.", "Take your cut."],
  ],
  :gold_base => 35, :gold_rank => 15, :done_rep => 3, :fail_rep => -2)

# --- Templates (Knights of the Flame, faction 410) -----------------------------

DF::QuestGen.template(
  :kind => :slay, :min_rank => 0, :guilds => [410],
  :titles   => ["The Flame's Charge in {place}", "A Menace in {place}"],
  :post_headers => ["BY ORDER OF THE FLAME.", "FOR SENTINEL."],
  :post     => ["{header} {Target}", "preys on the roads near {place}.", "End it. {days} days. {gold} gold."],
  :journal  => "The Order charges you to slay {target} near {place}. Report to the Knight Commander.",
  :cleared  => "The road is safe again. Report to the Knight Commander.",
  :reports  => [
    ["The roads are the safer for it. The Flame", "honors its own. Your reward."],
    ["Bravely done. Sentinel is in your debt —", "and so am I. Here."],
  ],
  :gold_base => 55, :gold_rank => 25, :done_rep => 5, :fail_rep => -3)

DF::QuestGen.template(
  :kind => :rescue, :min_rank => 0, :guilds => [410],
  :titles   => ["A Life to Save in {place}", "The Flame Answers: {place}"],
  :post_headers => ["RESCUE DETAIL.", "BY ORDER OF THE FLAME."],
  :post     => ["{header} {Target}", "is held in {place}.", "Bring them out. {days} days. {gold} gold."],
  :journal  => "The Order sends you to free {target} held in {place}. Report to the Knight Commander.",
  :cleared  => "{Target} is free. Report to the Knight Commander.",
  :spot_lines => [["\"A knight of the Flame? Thank the Eight.\"", "{Target} is free."],
                  ["You cut {target} loose. \"I can walk. Lead on.\""]],
  :reports  => [
    ["Freed and unharmed. That is what the Flame", "is for. Your reward, with honor."],
    ["A life saved is worth more than gold — but", "take this too. Well done."],
  ],
  :gold_base => 55, :gold_rank => 20, :done_rep => 6, :fail_rep => -3)

DF::QuestGen.template(
  :kind => :escort, :min_rank => 0, :guilds => [410],
  :titles   => ["Safe Passage from {place}", "The Flame's Escort: {place}"],
  :post_headers => ["ESCORT, BY THE FLAME.", "PROTECTION DETAIL."],
  :post     => ["{header} Bring {target}", "safely out of {place}", "to the order hall.", "{days} days. {gold} gold."],
  :journal  => "{Target} is stranded in {place}. Reach them and escort them in person to the order hall. Report to the Knight Commander.",
  :cleared  => "{Target} is with you. Get them safely to the order hall.",
  :spot_lines => [["\"A knight came for me? Thank the Eight.\"", "{Target} falls in behind you."],
                  ["\"Stay close, ser. I'll keep pace.\"", "{Target} follows you out."]],
  :reports  => [
    ["Delivered safe under the Flame's banner.", "That is honor. Your reward."],
    ["Whole and grateful. An escort worthy of", "the red. Take your pay."],
  ],
  :gold_base => 60, :gold_rank => 25, :done_rep => 6, :fail_rep => -3)

# --- Templates (Dark Brotherhood, faction 108) ---------------------------------

DF::QuestGen.template(
  :kind => :slay, :min_rank => 0, :guilds => [108],
  :titles   => ["A Contract in {place}", "The Night Mother's Will: {place}"],
  :post_headers => ["A LIFE IS OWED.", "BY THE NIGHT MOTHER."],
  :post     => ["{header} {Target}", "draws breath in {place}.", "End it. {days} days. {gold} gold."],
  :journal  => "The Night Mother marks {target} in {place} for death. Do the deed, then report to the Speaker.",
  :cleared  => "The contract is fulfilled. Report to the Speaker.",
  :reports  => [
    ["The Night Mother is pleased. No trace, no", "witnesses. Your blood-price."],
    ["A clean kill. The Brotherhood rewards its", "quiet hands. Take it."],
  ],
  :gold_base => 60, :gold_rank => 25, :done_rep => 5, :fail_rep => -3)

DF::QuestGen.template(
  :kind => :fetch, :min_rank => 0, :guilds => [108],
  :titles   => ["A Relic for the Sanctuary", "Dark Errand in {place}"],
  :post_headers => ["ACQUISITION.", "NIGHT WORK."],
  :targets  => ["a vial of nightshade essence", "a victim's sealed will",
                "a cursed blade", "the Night Mother's effigy"],
  :post     => ["{header} {target}", "is hidden in {place}.", "Bring it. {days} days. {gold} gold."],
  :journal  => "Retrieve {target} from {place} and bring it to the Speaker at the Sanctuary.",
  :cleared  => "I have {target}. Bring it to the Speaker.",
  :spot_lines => [["It is cold to the touch:", "{target}."],
                  ["You take it without a sound:", "{target}."]],
  :reports  => [
    ["The Sanctuary thanks you. Some things are", "best kept in the dark. Your fee."],
    ["Exactly as the Night Mother wished. Here", "is your due."],
  ],
  :gold_base => 55, :gold_rank => 20, :done_rep => 4, :fail_rep => -2)

DF::QuestGen.template(
  :kind => :deliver, :min_rank => 0, :guilds => [108],
  :titles   => ["A Black Sacrament to {place}", "Silent Word: {place}"],
  :post_headers => ["COURIER (SEALED IN WAX).", "DELIVER IN SILENCE."],
  :post     => ["{header}", "A black-sealed letter for a", "patron at the inn in {place}.", "{days} days. {gold} gold."],
  :journal  => "Carry the black-sealed letter to our patron at the inn in {place}, then report to the Speaker.",
  :cleared  => "The letter is delivered. Report to the Speaker.",
  :spot_lines => [["They see the black seal and go pale.", "The letter vanishes into their coat."],
                  ["\"So the Brotherhood answered.\" They take", "the letter without meeting your eyes."]],
  :reports  => [
    ["Our patron confirms receipt. Discretion", "pays well in our trade. Your fee."],
    ["No word spoken, none needed. The Sanctuary", "pays. Take it and go."],
  ],
  :gold_base => 40, :gold_rank => 15, :done_rep => 3, :fail_rep => -2)

# --- Templates (Knights of the Rose, faction 409) ------------------------------

DF::QuestGen.template(
  :kind => :slay, :min_rank => 0, :guilds => [409],
  :titles   => ["The Rose's Charge in {place}", "A Menace near {place}"],
  :post_headers => ["BY ORDER OF THE ROSE.", "FOR WAYREST."],
  :post     => ["{header} {Target}", "preys on the roads near {place}.", "End it. {days} days. {gold} gold."],
  :journal  => "The Order of the Rose charges you to slay {target} near {place}. Report to the Knight Commander.",
  :cleared  => "The road is safe again. Report to the Knight Commander.",
  :reports  => [
    ["The roads are the safer for it. The Rose", "honors courage. Your reward."],
    ["Bravely done. Wayrest is in your debt — and", "so is the Order. Here."],
  ],
  :gold_base => 55, :gold_rank => 25, :done_rep => 5, :fail_rep => -3)

DF::QuestGen.template(
  :kind => :rescue, :min_rank => 0, :guilds => [409],
  :titles   => ["A Life to Save in {place}", "The Rose Answers: {place}"],
  :post_headers => ["RESCUE DETAIL.", "BY THE ORDER OF THE ROSE."],
  :post     => ["{header} {Target}", "is held in {place}.", "Bring them out. {days} days. {gold} gold."],
  :journal  => "The Order sends you to free {target} held in {place}. Report to the Knight Commander.",
  :cleared  => "{Target} is free. Report to the Knight Commander.",
  :spot_lines => [["\"A knight of the Rose? Thank the Eight.\"", "{Target} is free."],
                  ["You cut {target} loose. \"Lead on, ser. I'll follow.\""]],
  :reports  => [
    ["Freed and unharmed. That is chivalry made", "real. Your reward, with honor."],
    ["A life saved outweighs any coin — but take", "this as well. Well done."],
  ],
  :gold_base => 55, :gold_rank => 20, :done_rep => 6, :fail_rep => -3)

DF::QuestGen.template(
  :kind => :escort, :min_rank => 0, :guilds => [409],
  :titles   => ["Safe Passage from {place}", "The Rose's Escort: {place}"],
  :post_headers => ["ESCORT, BY THE ROSE.", "PROTECTION DETAIL."],
  :post     => ["{header} Bring {target}", "safely out of {place}", "to the order hall.", "{days} days. {gold} gold."],
  :journal  => "{Target} is stranded in {place}. Reach them and escort them in person to the order hall. Report to the Knight Commander.",
  :cleared  => "{Target} is with you. Get them safely to the order hall.",
  :spot_lines => [["\"A knight came for me? Praise the Eight.\"", "{Target} falls in behind you."],
                  ["\"Stay close, ser. I'll keep pace.\"", "{Target} follows you out."]],
  :reports  => [
    ["Delivered safe under the Rose's banner.", "That is honor. Your reward."],
    ["Whole and grateful. An escort worthy of", "the Order. Take your pay."],
  ],
  :gold_base => 60, :gold_rank => 25, :done_rep => 6, :fail_rep => -3)

# --- Templates (Knights of the Dragon, faction 368) ----------------------------

DF::QuestGen.template(
  :kind => :slay, :min_rank => 0, :guilds => [368],
  :titles   => ["The Dragon's Charge in {place}", "A Menace near {place}"],
  :post_headers => ["BY ORDER OF THE DRAGON.", "FOR DAGGERFALL."],
  :post     => ["{header} {Target}", "preys on the roads near {place}.", "End it. {days} days. {gold} gold."],
  :journal  => "The Order of the Dragon charges you to slay {target} near {place}. Report to the Knight Commander.",
  :cleared  => "The road is safe again. Report to the Knight Commander.",
  :reports  => [
    ["The roads are the safer for it. The Dragon", "honors valor. Your reward."],
    ["Bravely done. Daggerfall is in your debt —", "and so is the Order. Here."],
  ],
  :gold_base => 55, :gold_rank => 25, :done_rep => 5, :fail_rep => -3)

DF::QuestGen.template(
  :kind => :rescue, :min_rank => 0, :guilds => [368],
  :titles   => ["A Life to Save in {place}", "The Dragon Answers: {place}"],
  :post_headers => ["RESCUE DETAIL.", "BY THE ORDER OF THE DRAGON."],
  :post     => ["{header} {Target}", "is held in {place}.", "Bring them out. {days} days. {gold} gold."],
  :journal  => "The Order sends you to free {target} held in {place}. Report to the Knight Commander.",
  :cleared  => "{Target} is free. Report to the Knight Commander.",
  :spot_lines => [["\"A knight of the Dragon? Thank the Eight.\"", "{Target} is free."],
                  ["You cut {target} loose. \"Lead on, ser.\""]],
  :reports  => [
    ["Freed and unharmed. That is the Dragon's", "purpose. Your reward, with honor."],
    ["A life saved outweighs any coin — but take", "this as well. Well done."],
  ],
  :gold_base => 55, :gold_rank => 20, :done_rep => 6, :fail_rep => -3)

DF::QuestGen.template(
  :kind => :escort, :min_rank => 0, :guilds => [368],
  :titles   => ["Safe Passage from {place}", "The Dragon's Escort: {place}"],
  :post_headers => ["ESCORT, BY THE DRAGON.", "PROTECTION DETAIL."],
  :post     => ["{header} Bring {target}", "safely out of {place}", "to the order hall.", "{days} days. {gold} gold."],
  :journal  => "{Target} is stranded in {place}. Reach them and escort them in person to the order hall. Report to the Knight Commander.",
  :cleared  => "{Target} is with you. Get them safely to the order hall.",
  :spot_lines => [["\"A knight came for me? Praise the Eight.\"", "{Target} falls in behind you."],
                  ["\"Stay close, ser. I'll keep pace.\"", "{Target} follows you out."]],
  :reports  => [
    ["Delivered safe under the Dragon's banner.", "That is honor. Your reward."],
    ["Whole and grateful. An escort worthy of", "the Order. Take your pay."],
  ],
  :gold_base => 60, :gold_rank => 25, :done_rep => 6, :fail_rep => -3)
