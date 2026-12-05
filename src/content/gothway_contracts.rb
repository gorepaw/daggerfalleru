#==============================================================================
# ** Gothway Garden Fighters Guild contracts  (Daggerfalleru content)
#------------------------------------------------------------------------------
#  The three handmade contracts on the Gothway guild hall's board (engine:
#  systems/contracts.rb). Their targets are events built by
#  tools/data/make_gothway.rb (cellar, orchard) and
#  tools/data/make_privateers_hold.rb (smugglers); switches in docs/ids.md.
#==============================================================================

module DF
  module GothwayContracts
    GUILD = 41
    GIVER = "Guildmaster Brannoc Hale"
  end
end

DF::Contracts.add(
  :key => "fg_cellar", :guild => 41, :rank => 0, :title => "Rats in the Store Cellar",
  :giver => DF::GothwayContracts::GIVER, :days => 3, :switch => 401, :kills => 3,
  :gold => 30, :done_rep => 5, :fail_rep => -2,
  :post => ["RAT-CATCHER WANTED. Something is chewing through",
            "the grain sacks under the General Store. Clear",
            "the cellar for Ilsa. Three days. 30 gold."],
  :text => "Rats are spoiling the stores under the Gothway General Store. " \
           "The cellar stairs are at the back of the shop. Clear it, then report to the guildmaster.",
  :cleared => "The cellar is clear. Report to Guildmaster Hale.",
  :report => ["Rats. Every hand in this guild started on rats.",
              "Ilsa sent word you'd done it clean. Here's",
              "your pay."])

DF::Contracts.add(
  :key => "fg_orchard", :guild => 41, :rank => 0, :title => "An Orc in the Orchard",
  :giver => DF::GothwayContracts::GIVER, :days => 5, :switch => 402, :kills => 1,
  :gold => 60, :done_rep => 5, :fail_rep => -2,
  :post => ["An orc deserter is camped in the Ostler orchard",
            "past the east gate, eating the windfalls and",
            "scaring off the pickers. Five days. 60 gold."],
  :text => "An orc is camped in the Ostler orchard, through the east gate. " \
           "Drive it out or cut it down, then report to the guildmaster.",
  :cleared => "The orchard is safe again. Report to Guildmaster Hale.",
  :report => ["An orc, and you on your own! Oswin Ostler's been",
              "in twice to thank the guild. Take your pay, and",
              "ask me about your standing sometime."])

DF::Contracts.add(
  :key => "fg_smugglers", :guild => 41, :rank => 1, :title => "Smugglers in the Hold",
  :giver => DF::GothwayContracts::GIVER, :days => 7, :switch => 403, :kills => 3,
  :item => "Smuggler's Ledger", :gold => 120, :done_rep => 8, :fail_rep => -4,
  :post => ["JOURNEYMEN AND ABOVE. Smugglers are landing cargo",
            "in the old privateer caves west of town. The",
            "warden wants them gone and their ledger brought",
            "back. Seven days. 120 gold."],
  :text => "Smugglers have moved into Privateer's Hold, down the west road. " \
           "Deal with them, take their ledger, and bring it to the guildmaster.",
  :cleared => "The smugglers are dealt with. Take the ledger to Guildmaster Hale.",
  :report => ["The ledger? Names, dates, a revenue man on the take.",
              "The warden will want every page of this. Good work,",
              "Journeyman."])
