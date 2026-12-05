#==============================================================================
# ** Quest journal  (Daggerfalleru)
#------------------------------------------------------------------------------
#  Quests are tracked by a key (any string or symbol; "fg_rats_1", :main_1).
#  Deadlines count in in-game days from the moment the quest starts, like
#  Daggerfall's "you have N days". When the calendar passes the deadline the
#  quest fails on its own (rest, travel and walking all count).
#
#  Script calls (events):
#    DF.quest_start("fg_rats", "Rats in the Cellar",
#                   :giver => "Guildmaster Aldo", :faction => 41, :days => 7,
#                   :text => "Clear the rats from the inn cellar.",
#                   :done_rep => 5, :fail_rep => -5)
#        All options are optional. :faction is an id or name (rep changes
#        and the journal line); :done_rep / :fail_rep change that faction's
#        rep when the quest ends. :switch => 401 turns that switch ON while
#        the quest is active (OFF when it ends), for event page conditions.
#        Returns false if the key was already used (pass :restart => true to
#        start a finished quest again). Finishing a quest for a guild you
#        belong to makes the guildmaster's rank review due at once.
#    DF.quest_note("fg_rats", "The innkeeper says they came from the sewer.")
#    DF.quest_set_stage("fg_rats", 1)      progress marker for your events (starts 0)
#    DF.quest_done("fg_rats")              optional text: DF.quest_done(k, "...")
#    DF.quest_fail("fg_rats")
#  Conditional branch (Script):
#    DF.quest_active?("fg_rats")   DF.quest_done?("fg_rats")
#    DF.quest_failed?("fg_rats")   DF.quest_days_left("fg_rats") <= 2
#    DF.quest_stage("fg_rats") == 1
#  Menu: "Journal" (added to Yanfly's menu, or the default menu without it).
#  Open from an event:  SceneManager.call(Scene_DFJournal)
#==============================================================================

module DF
  module QuestConfig
    MENU_NAME    = "Journal"
    TABS         = ["Active", "Finished"]
    NO_QUESTS    = "No quests."
    MSG_NEW      = "New quest: %s"
    MSG_DONE     = "Quest complete: %s"
    MSG_FAILED   = "Quest failed: %s"
    LOG_EXPIRED  = "Time ran out."
    LABEL_GIVER  = "From"
    LABEL_DUE    = "Due"
    LABEL_DONE   = "Completed"
    LABEL_FAILED = "Failed"
    DAYS_LEFT    = ["(today)", "(1 day left)", "(%d days left)"]
  end

  module Quests
    include QuestConfig
    module_function

    def all;  $game_party.df_quests;      end
    def get(key); all[key.to_s];          end
    def now;  DF.cal.total;               end

    def start(key, title, opts = {})
      key = key.to_s
      return false if all[key] && !opts[:restart]
      fac = opts[:faction] && DF::Factions.id(opts[:faction])
      q = { :title => title.to_s, :giver => opts[:giver], :faction => fac,
            :state => :active, :start => now, :finish => nil,
            :deadline => opts[:days] ? now + (opts[:days] * MINUTES_PER_DAY).round : nil,
            :done_rep => opts[:done_rep].to_i, :fail_rep => opts[:fail_rep].to_i, :log => [],
            :switch => opts[:switch] }
      q[:log] << [now, opts[:text].to_s] if opts[:text]
      all.delete(key)
      all[key] = q
      $game_switches[q[:switch]] = true if q[:switch]
      DF::Skills.popup(sprintf(MSG_NEW, q[:title]))
      true
    end

    def note(key, text)
      q = get(key)
      return false unless q
      q[:log] << [now, text.to_s]
      true
    end

    def finish(key, state, text = nil)
      q = get(key)
      return false unless q && q[:state] == :active
      q[:log] << [now, text.to_s] if text
      q[:state], q[:finish] = state, now
      $game_switches[q[:switch]] = false if q[:switch]
      rep = state == :done ? q[:done_rep] : q[:fail_rep]
      DF::Factions.change_rep(q[:faction], rep, true) if q[:faction] && rep != 0
      DF::Factions.review_due(q[:faction]) if q[:faction] && state == :done
      DF::Skills.popup(sprintf(state == :done ? MSG_DONE : MSG_FAILED, q[:title]))
      true
    end

    def state(key);  (q = get(key)) ? q[:state] : nil; end
    def stage(key);  (q = get(key)) ? (q[:stage] || 0) : 0; end

    def set_stage(key, n)
      q = get(key)
      return false unless q
      q[:stage] = n.to_i
      true
    end

    # Whole days left before the deadline (0 = due today), or nil.
    def days_left(key)
      q = get(key)
      return nil unless q && q[:deadline] && q[:state] == :active
      [(q[:deadline] - now) / MINUTES_PER_DAY, 0].max
    end

    # Called whenever game time passes.
    def check_deadlines
      all.each do |key, q|
        next unless q[:state] == :active && q[:deadline] && now >= q[:deadline]
        finish(key, :failed, LOG_EXPIRED)
      end
    end

    # Active quests by nearest deadline; finished ones newest first.
    def list(tab)
      if tab == 0
        all.select { |_, q| q[:state] == :active }.sort_by { |_, q| [q[:deadline] || 1 << 40, q[:start]] }
      else
        all.select { |_, q| q[:state] != :active }.sort_by { |_, q| -q[:finish] }
      end
    end

    MINUTES_PER_DAY = DF::CalendarConfig::MINUTES_PER_DAY
  end

  def self.quest_start(key, title, opts = {}); Quests.start(key, title, opts);       end
  def self.quest_note(key, text);              Quests.note(key, text);               end
  def self.quest_done(key, text = nil);        Quests.finish(key, :done, text);      end
  def self.quest_fail(key, text = nil);        Quests.finish(key, :failed, text);    end
  def self.quest_state(key);                   Quests.state(key);                    end
  def self.quest_active?(key);                 Quests.state(key) == :active;         end
  def self.quest_done?(key);                   Quests.state(key) == :done;           end
  def self.quest_failed?(key);                 Quests.state(key) == :failed;         end
  def self.quest_days_left(key);               Quests.days_left(key);                end
  def self.quest_stage(key);                   Quests.stage(key);                    end
  def self.quest_set_stage(key, n);            Quests.set_stage(key, n);             end
end

class Game_Party
  def df_quests; @df_quests ||= {}; end
end

class DF::Calendar
  alias df_quests_advance advance
  def advance(minutes)
    df_quests_advance(minutes)
    return unless $game_system && $game_system.df_calendar.equal?(self) && $game_party
    DF::Quests.check_deadlines
  end
end

#==============================================================================
# ** Journal windows and scene
#==============================================================================
class Window_DFQuestTabs < Window_HorzCommand
  def initialize; super(0, 0); end
  def window_width; Graphics.width; end
  def col_max; 2; end
  def make_command_list
    DF::QuestConfig::TABS.each_with_index do |t, i|
      add_command("#{t} (#{DF::Quests.list(i).size})", i == 0 ? :active : :finished)
    end
  end
end

class Window_DFQuestList < Window_Selectable
  attr_reader :tab
  attr_accessor :detail_window

  def initialize(y)
    super(0, y, 200, Graphics.height - y)
    @tab = 0
    refresh
  end

  def tab=(t); return if @tab == t; @tab = t; select(0); refresh; end
  def item_max; [@data ? @data.size : 0, 1].max; end
  def key; @data && @data[index] ? @data[index][0] : nil; end

  def refresh
    @data = DF::Quests.list(@tab)
    create_contents
    draw_all_items
  end

  def draw_item(i)
    r = item_rect_for_text(i)
    if @data.empty?
      change_color(normal_color, false)
      draw_text(r, DF::QuestConfig::NO_QUESTS)
      return
    end
    q = @data[i][1]
    change_color(q[:state] == :failed ? knockout_color : normal_color, q[:state] != :done)
    draw_text(r, q[:title])
  end

  def update_help; @detail_window.key = key if @detail_window; end
  def call_update_help; update_help if active; end
end

class Window_DFQuestDetail < Window_Base
  def initialize(x, y)
    super(x, y, Graphics.width - x, Graphics.height - y)
    @key = nil
    refresh
  end

  def key=(k); return if @key == k && k; @key = k; refresh; end

  def refresh
    contents.clear
    q = @key && DF::Quests.get(@key)
    return unless q
    c = DF::QuestConfig
    y = 0
    change_color(normal_color)
    draw_text(0, y, contents_width, line_height, q[:title]); y += line_height
    if q[:giver] || q[:faction]
      from = [q[:giver], q[:faction] && DF::FACTIONS[q[:faction]] && DF::FACTIONS[q[:faction]][0]].compact.join(", ")
      y = draw_field(y, c::LABEL_GIVER, from)
    end
    case q[:state]
    when :active
      if q[:deadline]
        n = DF::Quests.days_left(@key)
        left = sprintf(c::DAYS_LEFT[[n, 2].min], n)
        y = draw_field(y, c::LABEL_DUE, "#{DF::Calendar.date_at(q[:deadline])} #{left}")
      end
    when :done   then y = draw_field(y, c::LABEL_DONE, DF::Calendar.date_at(q[:finish]))
    when :failed then y = draw_field(y, c::LABEL_FAILED, DF::Calendar.date_at(q[:finish]))
    end
    y += line_height / 2
    q[:log].reverse.each do |when_, text|
      break if y >= contents_height
      change_color(system_color)
      draw_text(0, y, contents_width, line_height, DF::Calendar.date_at(when_)); y += line_height
      change_color(normal_color)
      df_wrap(text, contents_width).each do |line|
        break if y >= contents_height
        draw_text(0, y, contents_width, line_height, line); y += line_height
      end
    end
  end

  def draw_field(y, label, text)
    change_color(system_color)
    lw = text_size(label + " ").width
    draw_text(0, y, lw, line_height, label)
    change_color(normal_color)
    df_wrap(text, contents_width - lw).each { |l| draw_text(lw, y, contents_width - lw, line_height, l); y += line_height }
    y
  end
end

class Scene_DFJournal < Scene_MenuBase
  def start
    super
    @tabs = Window_DFQuestTabs.new
    @tabs.set_handler(:cancel, method(:return_scene))
    @tabs.deactivate
    y = @tabs.height
    @list = Window_DFQuestList.new(y)
    @detail = Window_DFQuestDetail.new(@list.width, y)
    @list.detail_window = @detail
    @list.set_handler(:cancel, method(:return_scene))
    @list.set_handler(:pagedown, method(:next_tab))
    @list.set_handler(:pageup, method(:next_tab))
    @list.select(0)
    @list.activate
    @list.update_help
  end

  # Left/right or Q/W switch tabs.
  def update
    super
    return unless @list.active && (Input.trigger?(:LEFT) || Input.trigger?(:RIGHT))
    Sound.play_cursor
    next_tab
  end

  def next_tab
    @list.tab = 1 - @list.tab
    @tabs.select(@list.tab)
    @list.activate
    @list.update_help
  end
end

#==============================================================================
# ** Menu command
#==============================================================================
if defined?(YEA::MENU)
  YEA::MENU::CUSTOM_COMMANDS[:df_journal] = [DF::QuestConfig::MENU_NAME, 0, 0, :command_df_journal]
  unless YEA::MENU::COMMANDS.include?(:df_journal)
    YEA::MENU::COMMANDS.insert(YEA::MENU::COMMANDS.index(:save) || YEA::MENU::COMMANDS.size, :df_journal)
  end
else
  class Window_MenuCommand
    alias df_journal_add_original_commands add_original_commands
    def add_original_commands
      df_journal_add_original_commands
      add_command(DF::QuestConfig::MENU_NAME, :df_journal)
    end
  end
  class Scene_Menu
    alias df_journal_create_command_window create_command_window
    def create_command_window
      df_journal_create_command_window
      @command_window.set_handler(:df_journal, method(:command_df_journal))
    end
  end
end

class Scene_Menu
  def command_df_journal; SceneManager.call(Scene_DFJournal); end
end
