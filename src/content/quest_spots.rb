#==============================================================================
# ** Quest spot registrations  (Daggerfalleru content)
#------------------------------------------------------------------------------
#  Registers dungeons and quest templates for the procedural quest generator
#  (systems/quest_gen.rb).  Quest spot events are placed by
#  tools/data/make_quest_spots.rb — run it after the dungeon generators.
#==============================================================================

# --- Dungeons ----------------------------------------------------------------

DF::QuestGen.dungeon(
  :key => "privateers_hold",
  :map => "Privateer's Hold",
  :region => :gothway,
  :tier => 1,
  :short_name => "Privateer's Hold",
  :spots => [
    { :key => "ph_qspot_1", :switch => 404, :enemy_name => "rats",
      :event_name => "QS: Hold vermin",
      :troop_name => "PH: Rat", :char => "Monster3", :index => 4 },
    { :key => "ph_qspot_2", :switch => 405, :enemy_name => "a giant bat",
      :event_name => "QS: Hold bat",
      :troop_name => "PH: Giant Bat", :char => "Monster3", :index => 0 },
  ]
)

DF::QuestGen.dungeon(
  :key => "barrowmere_crypt",
  :map => "Barrowmere Crypt",
  :region => :gothway,
  :tier => 2,
  :short_name => "Barrowmere Crypt",
  :spots => [
    { :key => "bm_qspot_1", :switch => 406, :enemy_name => "a skeletal warrior",
      :event_name => "QS: Crypt skeleton",
      :troop_name => "BM: Skeletal Warrior", :char => "Monster4", :index => 2 },
    { :key => "bm_qspot_2", :switch => 407, :enemy_name => "a zombie",
      :event_name => "QS: Crypt undead",
      :troop_name => "BM: Zombie", :char => "Monster4", :index => 0 },
  ]
)

# --- Templates ---------------------------------------------------------------

DF::QuestGen.template(
  :min_rank => 0,
  :guilds   => [41],
  :titles   => ["Trouble in %s", "Creature in %s", "Clear %s"],
  :post_headers => ["WORK AVAILABLE.", "GUILD BUSINESS."],
  :journal  => "A creature has been reported in %s. Find and kill %s, then report to the guildmaster.",
  :cleared  => "Target dealt with. Report to the guildmaster.",
  :reports  => [
    ["Clean work. The guild's name stays solid", "around here because of jobs like this.", "Here's your pay."],
    ["One less thing for the locals to worry", "about. You've earned this."],
    ["Heard you handled it. Quick and quiet,", "the way we like it. Take your gold."],
  ],
  :days      => 5,
  :gold_base => 40, :gold_rank => 20,
  :done_rep  => 4, :fail_rep => -2
)

DF::QuestGen.template(
  :min_rank => 1,
  :guilds   => [41],
  :titles   => ["Hunt in %s", "Dangerous Beast in %s"],
  :post_headers => ["JOURNEYMEN AND ABOVE.", "ARMED RESPONSE NEEDED."],
  :journal  => "Something dangerous has taken up residence in %s. Clear out %s and report to the guildmaster.",
  :cleared  => "Target eliminated. Report to the guildmaster.",
  :reports  => [
    ["Journeyman's work, that. Nasty piece of", "business from what I hear. Well done."],
    ["The area's clear, that's what the reports", "say. Here's your payment."],
  ],
  :days      => 7,
  :gold_base => 80, :gold_rank => 30,
  :done_rep  => 6, :fail_rep => -3
)
