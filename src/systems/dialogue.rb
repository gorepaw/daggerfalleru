#==============================================================================
# ** Dialogue topics
#------------------------------------------------------------------------------
#  A small "ask about..." menu any town NPC can offer, pulling from live world
#  state: which guilds post work in this town (DF::QuestGen::GUILDS), compass
#  directions and rough travel time to the other towns (overworld positions),
#  and rumours mixed from the player's faction standing, the main quest and
#  town flavour.
#
#  An NPC event calls, from a script command:
#      df_topics("OW: Sentinel City",
#                :greeting => "Crier clears his throat.",
#                :rumors   => ["Local line one.", "Local line two."])
#
#  `here` is the overworld event name of the town the NPC stands in (the same
#  string used as a guild's :ow).  Lines are kept inside the message window
#  (~44 chars); multi-line boxes use "\n".
#==============================================================================

module DF
  module Topics
    module_function

    # Overworld event names of the towns we can route between (the towns that
    # have at least one guild registered).
    def towns
      DF::QuestGen::GUILDS.values.map { |g| g[:ow] }.compact.uniq
    end

    def short(ow)
      ow.to_s.sub(/\AOW:\s*/, "")
    end

    # Faction ids of guilds/orders that post work in the town `here`.
    def guilds_here(here)
      DF::QuestGen::GUILDS.select { |_id, g| g[:ow] == here }.keys
    end

    # "Any work?" — one short box per guild/order in this town.
    def work_lines(here)
      ids = guilds_here(here)
      return ["No guild posts work here. Try one of", "the cities on the main roads."] if ids.empty?
      boxes = []
      ids.each do |id|
        name = DF::Factions.name(id)
        if DF.member?(id)
          title = DF::Factions.title(id)
          rank  = title ? "You're #{title} there." : "You're a member there."
          extra = DF::Contracts.active(id) ? "You've unfinished work for them." : "The board is open to you."
          boxes << "#{name}:\n#{rank}\n#{extra}"
        else
          boxes << "#{name}:\nJoin them to take their contracts."
        end
      end
      boxes
    end

    # Compass word from town a to town b (overworld coords; +y is south).
    def bearing(a, b)
      dx = b[0] - a[0]
      dy = b[1] - a[1]
      ns = dy < 0 ? "north" : (dy > 0 ? "south" : "")
      ew = dx > 0 ? "east"  : (dx < 0 ? "west"  : "")
      ns = "" if dy.abs * 2 < dx.abs       # mostly east/west
      ew = "" if dx.abs * 2 < dy.abs       # mostly north/south
      word = ns + ew
      word.empty? ? "close by" : word
    end

    # One-way days on foot, at least 1.
    def days_to(here, there)
      [(DF::QuestGen.round_trip_days(here, there) / 2.0).ceil, 1].max
    end

    # [[ow_name, label, bearing, days], ...] to the other towns, nearest first.
    def destinations(here)
      a = DF::QuestGen.ow_pos(here)
      return [] unless a
      (towns - [here]).map do |t|
        b = DF::QuestGen.ow_pos(t)
        b ? [t, short(t), bearing(a, b), days_to(here, t)] : nil
      end.compact.sort_by { |d| d[3] }
    end

    GENERIC_RUMORS = [
      "The roads are safer by day. Bandits and\nworse favour the dark.",
      "Guild work pays, but read the contract.\nA deadline's a deadline.",
      "They say the old dungeons are full of the\nrestless dead. And gold, for the bold.",
      "A traveller with coin is a traveller with\nfriends. And enemies.",
    ]

    # A single rumour line, mixing town flavour, live standing and the arc.
    def rumor(_here, extra = [])
      pool = []
      pool.concat(extra)
      pool.concat(GENERIC_RUMORS)
      pool << "They say you've taken up with one of\nthe guilds. Word travels." if DF::Factions.guilds.any?
      pool << "There's talk of a foreigner stirring\nup the courts. Dangerous business." if DF::MainQuest.stage != :start
      pool.sample
    end
  end
end

#--- the interpreter-side menu -------------------------------------------------
class Game_Interpreter
  def df_topics(here, opts = {})
    df_say(opts[:greeting]) if opts[:greeting]
    rumors = opts[:rumors] || []
    loop do
      case df_choose(opts[:prompt], ["Any work?", "Directions", "Rumours", "Never mind"])
      when 0
        DF::Topics.work_lines(here).each { |box| df_say(box) }
      when 1
        dests = DF::Topics.destinations(here)
        if dests.empty?
          df_say("I know of nowhere else from here.")
        else
          labels = dests.map { |d| d[1] } + ["Never mind"]
          pick = df_choose("Where to?", labels)
          if pick < dests.size
            _ow, label, bear, days = dests[pick]
            unit = days == 1 ? "day" : "days"
            df_say("#{label} lies to the #{bear},\nabout #{days} #{unit} on foot.")
          end
        end
      when 2
        line = DF::Topics.rumor(here, rumors)
        df_say(line) if line
      else
        break
      end
    end
  end
end
