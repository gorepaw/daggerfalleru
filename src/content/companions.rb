#==============================================================================
# ** Companion roster  (Daggerfalleru content)
#------------------------------------------------------------------------------
#  The premade companions. Engine: systems/companions.rb. Actors + inn events:
#  tools/data/make_companions.rb (which reads these tables). Change people here.
#
#  HIRELINGS: paid mercs, 2-3 per class across the 8 races, each with a home
#  city inn. Most appear only on that inn's rotating "sellswords" board; one per
#  city (:standing) also stands as a named NPC you can hire directly.
#  STORY: a few free companions who join once their gate is met.
#
#  Graphics are RTP placeholders chosen by race; swap them in the art pass.
#  Actor ids come from DF::CompanionsConfig (hirelings 20.., story 80..).
#==============================================================================

module DF
  module Companions
    CLASS_ORDER = %w(Mage Spellsword Battlemage Sorcerer Healer Nightblade Bard
                     Burglar Rogue Acrobat Thief Assassin Monk Archer Ranger
                     Barbarian Warrior Knight)

    CLASS_ID = { "Mage" => 2, "Spellsword" => 3, "Battlemage" => 4, "Sorcerer" => 5,
                 "Healer" => 6, "Nightblade" => 7, "Bard" => 8, "Burglar" => 9,
                 "Rogue" => 10, "Acrobat" => 11, "Thief" => 12, "Assassin" => 13,
                 "Monk" => 14, "Archer" => 15, "Ranger" => 16, "Barbarian" => 17,
                 "Warrior" => 18, "Knight" => 19 }

    # Daily wage in gold, by class (rough power tiering).
    WAGE = { "Mage" => 24, "Sorcerer" => 26, "Battlemage" => 26, "Spellsword" => 22,
             "Healer" => 22, "Nightblade" => 22, "Knight" => 26, "Warrior" => 22,
             "Barbarian" => 20, "Assassin" => 20, "Rogue" => 18, "Ranger" => 18,
             "Archer" => 16, "Monk" => 16, "Thief" => 14, "Burglar" => 14,
             "Bard" => 14, "Acrobat" => 12 }

    # Starting kit by class: [weapon, head, body, shield] item names (nil = none).
    # make_companions.rb looks each up by name and equips what the class can wear.
    GEAR = {
      "Mage"       => ["Iron Staff", "Apprentice's Hood", "Apprentice's Robes", nil],
      "Sorcerer"   => ["Iron Staff", "Apprentice's Hood", "Apprentice's Robes", nil],
      "Healer"     => ["Iron Staff", "Apprentice's Hood", "Apprentice's Robes", nil],
      "Battlemage" => ["Iron Mace", "Apprentice's Hood", "Leather Cuirass", nil],
      "Spellsword" => ["Iron Longsword", "Leather Helm", "Leather Cuirass", nil],
      "Nightblade" => ["Iron Dagger", "Leather Helm", "Leather Cuirass", nil],
      "Bard"       => ["Iron Shortsword", "Leather Helm", "Leather Cuirass", nil],
      "Burglar"    => ["Iron Dagger", "Leather Helm", "Leather Cuirass", nil],
      "Rogue"      => ["Iron Shortsword", "Leather Helm", "Leather Cuirass", nil],
      "Acrobat"    => ["Iron Dagger", "Leather Helm", "Leather Cuirass", nil],
      "Thief"      => ["Iron Dagger", "Leather Helm", "Leather Cuirass", nil],
      "Assassin"   => ["Iron Shortsword", "Leather Helm", "Leather Cuirass", nil],
      "Monk"       => [nil, "Leather Helm", "Leather Cuirass", nil],
      "Archer"     => ["Iron Bow", "Leather Helm", "Leather Cuirass", nil],
      "Ranger"     => ["Iron Bow", "Leather Helm", "Leather Cuirass", nil],
      "Barbarian"  => ["Iron Battleaxe", "Leather Helm", "Leather Cuirass", nil],
      "Warrior"    => ["Iron Longsword", "Iron Helm", "Iron Cuirass", nil],
      "Knight"     => ["Iron Longsword", "Iron Helm", "Iron Cuirass", "Iron Round Shield"],
    }

    # RTP character/face file per race (same name serves both folders).
    RACE_GFX = { "Breton" => "Actor1", "Nord" => "Actor2", "Redguard" => "Actor3",
                 "Dark Elf" => "People1", "High Elf" => "People2", "Wood Elf" => "People3",
                 "Khajiit" => "People4", "Argonian" => "People4", "Orc" => "Actor2" }

    CLASS_FLAVOR = {
      "Mage"       => "trades spellcraft for coin and asks few questions.",
      "Spellsword" => "fights with steel in one hand and fire in the other.",
      "Battlemage" => "wades into the fray trailing smoke and ruin.",
      "Sorcerer"   => "drinks magicka from the air and spends it freely.",
      "Healer"     => "mends what the road breaks, for a fair wage.",
      "Nightblade" => "works in shadow and would rather you didn't ask how.",
      "Bard"       => "sings for supper and stabs for gold.",
      "Burglar"    => "can open most things that are meant to stay shut.",
      "Rogue"      => "has a quick blade and a quicker exit.",
      "Acrobat"    => "goes where walls say no and lands on both feet.",
      "Thief"      => "promises to only rob the enemy, mostly.",
      "Assassin"   => "charges by the life and never misses a payment.",
      "Monk"       => "needs no blade and little pay, only purpose.",
      "Archer"     => "can put a shaft through a coin at forty paces.",
      "Ranger"     => "knows the wilds and whatever lives in them.",
      "Barbarian"  => "swings an axe and counts the wounded afterward.",
      "Warrior"    => "is a blade for hire and proud of the trade.",
      "Knight"     => "keeps an oath so long as the oath keeps paying.",
    }

    # class => [[race, given name], ...]
    TABLE = {
      "Mage"       => [["High Elf", "Cirmo"], ["Breton", "Aleron"]],
      "Spellsword" => [["Breton", "Jienne"], ["Nord", "Torvald"]],
      "Battlemage" => [["Dark Elf", "Dravos"], ["High Elf", "Earelen"], ["Orc", "Durgob"]],
      "Sorcerer"   => [["High Elf", "Quenandil"], ["Dark Elf", "Nelara"]],
      "Healer"     => [["Breton", "Mirelle"], ["Argonian", "Scale-Song"]],
      "Nightblade" => [["Dark Elf", "Veloth"], ["Khajiit", "Do'rzhan"]],
      "Bard"       => [["Breton", "Perrin"], ["Wood Elf", "Gaenor"], ["Redguard", "Suhayl"]],
      "Burglar"    => [["Khajiit", "Khayla"], ["Wood Elf", "Nilwe"]],
      "Rogue"      => [["Redguard", "Rashid"], ["Nord", "Hrefna"]],
      "Acrobat"    => [["Wood Elf", "Elsweth"], ["Khajiit", "Ra'zhid"]],
      "Thief"      => [["Khajiit", "Ahnassi"], ["Argonian", "Deekus"], ["Wood Elf", "Faendal"]],
      "Assassin"   => [["Dark Elf", "Sadri"], ["Argonian", "Walks-in-Shade"]],
      "Monk"       => [["Redguard", "Nadifa"], ["Khajiit", "Khadar"]],
      "Archer"     => [["Wood Elf", "Elswyr"], ["Redguard", "Jomag"]],
      "Ranger"     => [["Wood Elf", "Areldil"], ["Nord", "Sigrid"]],
      "Barbarian"  => [["Nord", "Ulfgar"], ["Orc", "Mazoga"], ["Redguard", "Dakar"]],
      "Warrior"    => [["Nord", "Brjolf"], ["Redguard", "Zahra"], ["Orc", "Grommok"]],
      "Knight"     => [["Breton", "Cadwell"], ["Nord", "Agnar"]],
    }

    # --- build the hireling list -----------------------------------------------
    HIRELINGS = []
    CITIES_ORDER = %w(gothway daggerfall sentinel wayrest)
    _idx = 0
    _gfx_n = Hash.new(0)
    CLASS_ORDER.each do |cls|
      (TABLE[cls] || []).each do |race, name|
        gfx = RACE_GFX[race]
        gi  = _gfx_n[gfx] % 8
        _gfx_n[gfx] += 1
        HIRELINGS << {
          :key => "#{cls}_#{race}".downcase.gsub(/[^a-z]+/, "_"),
          :actor_id   => CompanionsConfig::FIRST_HIRELING_ACTOR + _idx,
          :name       => name, :race => race,
          :class_name => cls, :class_id => CLASS_ID[cls], :wage => WAGE[cls],
          :city => CITIES_ORDER[_idx % CITIES_ORDER.size], :standing => false,
          :gfx => gfx, :gidx => gi,
          :bio => "#{name}, a #{race} #{cls.downcase}, #{CLASS_FLAVOR[cls]}",
        }
        _idx += 1
      end
    end

    # One standing (named, walk-up) merc per city: the first martial one there.
    _martial = %w(Warrior Knight Barbarian Rogue Ranger Archer Spellsword)
    CITIES_ORDER.each do |city|
      e = HIRELINGS.find { |x| x[:city] == city && _martial.include?(x[:class_name]) }
      e[:standing] = true if e
    end

    # --- free story companions ---------------------------------------------------
    # :inn is the inn map that hosts them; :gate is checked by story_ready?.
    STORY = [
      { :key => "edric", :actor_id => CompanionsConfig::FIRST_STORY_ACTOR + 0,
        :name => "Edric Vane", :race => "Breton", :class_name => "Knight",
        :class_id => CLASS_ID["Knight"], :inn => "Daggerfall Inn", :gate => :guild,
        :gfx => "Actor1", :gidx => 6,
        :bio => "A scarred knight sets down his cup. \"You're guild, aren't you? So was I,\n" \
                "before Cryngaine. I've a debt to the living. Let me ride with you — no pay.\"",
        :wait => "\"Prove yourself to a guild first. I don't follow strangers.\"",
        :yes => "\"Gladly.\"", :no => "\"Later, perhaps.\"",
        :join => "Edric clasps your arm. \"Then my blade is yours.\"" },

      { :key => "saffir", :actor_id => CompanionsConfig::FIRST_STORY_ACTOR + 1,
        :name => "Saffir", :race => "Redguard", :class_name => "Healer",
        :class_id => CLASS_ID["Healer"], :inn => "Sentinel Inn", :gate => :none,
        :gfx => "Actor3", :gidx => 1,
        :bio => "A healer in Sentinel white looks you over. \"You walk like someone the\n" \
                "road keeps biting. I mend folk for the asking — I'd sooner travel than wait\n" \
                "for the dying to find me.\"",
        :yes => "\"Come with me.\"", :no => "\"Not yet.\"",
        :join => "Saffir shoulders her satchel. \"Lead on, then. Try not to bleed.\"" },

      { :key => "vael", :actor_id => CompanionsConfig::FIRST_STORY_ACTOR + 2,
        :name => "Vael", :race => "Dark Elf", :class_name => "Nightblade",
        :class_id => CLASS_ID["Nightblade"], :inn => "Wayrest Inn", :gate => :mainquest,
        :gfx => "People1", :gidx => 5,
        :bio => "A hooded Dunmer speaks without turning. \"The Emperor's errand, yes? I know\n" \
                "the people you're bound to anger. You'll want eyes that work in the dark.\n" \
                "I ask no coin — only to be there when it ends.\"",
        :wait => "\"Come back when you're on the Emperor's business. Then we'll talk.\"",
        :yes => "\"I could use you.\"", :no => "\"Not now.\"",
        :join => "Vael melts from the shadow to your side. \"Good. Pretend I'm not here.\"" },
    ]

    # --- escortees ---------------------------------------------------------------
    # Generic civilians the escort quests put in your charge. One is pulled from
    # the pool when an escort begins, renamed to the quest's target, levelled to
    # the party leader so it survives the trip, and dismissed when the job is
    # paid out (systems/companions.rb: take_escortee / release_escortee).
    ESCORTS = [
      { :actor_id => 90, :name => "Escorted Traveler", :class_name => "Bard", :class_id => CLASS_ID["Bard"], :gfx => "People2", :gidx => 7 },
      { :actor_id => 91, :name => "Escorted Traveler", :class_name => "Bard", :class_id => CLASS_ID["Bard"], :gfx => "People3", :gidx => 2 },
      { :actor_id => 92, :name => "Escorted Traveler", :class_name => "Bard", :class_id => CLASS_ID["Bard"], :gfx => "People4", :gidx => 3 },
    ]
  end
end
