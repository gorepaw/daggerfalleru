#==============================================================================
# ** Class pick and character sheet  (Daggerfalleru)
#------------------------------------------------------------------------------
#  Class pick (opening, or anywhere):
#    Script command:  df_choose_class            party leader, must choose
#                     df_choose_class(3, true)   actor 3, may cancel
#    Lists every class whose career is in DF::CAREERS (classes 2-19) with its
#    HP per level, advancement, attributes, skills, restrictions and specials.
#    Choosing one changes the actor's class (level kept), rerolls the career's
#    starting skills the Daggerfall way and fully heals.
#
#  Character sheet: menu command "Character" (replaces Status; set
#  REPLACE_STATUS = false to keep both). Header with level progress, then two
#  pages (Left/Right): attributes + guild standing, and all 35 skills grouped
#  primary / major / minor / miscellaneous. Q/W switch party members.
#
#  Attributes shown: STR=ATK INT=MAT WIL=MDF END=DEF SPD=AGI LUC=LUK (class
#  base params), AGI and PER from the class note (<df_agility> <df_personality>).
#==============================================================================

module DF
  module CharacterConfig
    MENU_NAME      = "Character"
    REPLACE_STATUS = true
    ATTRS          = ["Strength", "Intelligence", "Willpower", "Agility",
                      "Endurance", "Personality", "Speed", "Luck"]
    ATTR_SHORT     = %w(STR INT WIL AGI END PER SPD LUC)
    PAGES          = ["Attributes", "Skills"]
    SKILL_GROUPS   = ["Primary", "Major", "Minor", "Miscellaneous"]
    PICK_HELP      = "Choose a class for %s."
    PICK_CONFIRM   = ["Become a %s", "Choose again"]
    NO_GUILDS      = "Not a member of any guild."
    LABELS = { :hp => "HP per level", :adv => "Advancement", :adv_note => "(lower is faster)",
               :primary => "Primary", :major => "Major", :minor => "Minor",
               :forbidden => "Forbidden", :expert => "Expert", :special => "Special",
               :next_level => "Next level", :guilds => "Guilds", :day => "Day" }
  end

  module Character
    include CharacterConfig
    module_function

    # [[class_id, career name], ...] in database order.
    def career_classes
      ($data_classes.compact.map do |c|
        name = (c.note =~ /<career:\s*([^>]+)>/i) ? $1.strip : c.name
        DF::Skills.career(name) ? [c.id, name] : nil
      end).compact
    end

    def apply_class(actor, class_id)
      actor.change_class(class_id, true)   # keep exp, so the level stays
      actor.df_init_skills
      actor.recover_all
      true
    end

    def note_value(actor, tag, default)
      (actor.class.note =~ /<#{tag}:\s*(\d+)>/i) ? $1.to_i : default
    end

    # The 8 Daggerfall attributes in ATTRS order.
    def attributes(actor)
      [actor.param_base(2), actor.param_base(4), actor.param_base(5),
       note_value(actor, "df_agility", 50), actor.param_base(3),
       note_value(actor, "df_personality", 50), actor.param_base(6), actor.param_base(7)]
    end

    # [points into this level, points per level] for the level-up formula.
    def level_progress(actor)
      c = DF::SkillConfig
      points = actor.df_level_sum - actor.df_start_sum + c::LEVEL_OFFSET
      [[points - actor.level * c::POINTS_PER_LEVEL, 0].max, c::POINTS_PER_LEVEL]
    end

    def words(list)
      list.map { |s| s.to_s.tr("_", " ") }.join(", ")
    end

    def skill_names(ids)
      ids.map { |i| DF::SkillConfig::NAMES[i] }.join(", ")
    end

    # [[label, text], ...] describing a career for the class pick.
    def career_lines(k)
      l = LABELS
      a = k[:attrs] || []
      lines = [[l[:hp], k[:hp_per_level].to_s],
               [l[:adv], "x#{k[:advancement]} #{l[:adv_note]}"],
               ["", ATTR_SHORT.each_with_index.map { |n, i| "#{n} #{a[i]}" }[0, 4].join("  ")],
               ["", ATTR_SHORT.each_with_index.map { |n, i| "#{n} #{a[i]}" }[4, 4].join("  ")],
               [l[:primary], skill_names(k[:primary])],
               [l[:major], skill_names(k[:major])],
               [l[:minor], skill_names(k[:minor])]]
      forb = []
      forb << "weapons: " + words(k[:forbidden_weapons]) unless k[:forbidden_weapons].empty?
      forb << "armor: " + words(k[:forbidden_armor]) unless k[:forbidden_armor].empty?
      forb << "shields: " + words(k[:forbidden_shields]) unless k[:forbidden_shields].empty?
      forb << "materials: " + words(k[:forbidden_materials]) unless k[:forbidden_materials].empty?
      lines << [l[:forbidden], forb.join("; ")] unless forb.empty?
      lines << [l[:expert], words(k[:expert_weapons])] unless k[:expert_weapons].empty?
      spec = k[:tol].map { |eff, lvl| "#{lvl.to_s.tr('_', ' ')} to #{eff}" }
      spec += k[:abilities].map { |s| s.to_s.tr("_", " ") }
      [:bonus_vs, :phobia, :regeneration, :rapid_healing, :spell_absorption,
       :darkness_magery, :light_magery].each do |key|
        next if k[key].empty?
        spec << "#{key.to_s.tr('_', ' ')} (#{words(k[key])})"
      end
      lines << [l[:special], spec.join("; ")] unless spec.empty?
      lines
    end
  end
end

#==============================================================================
# ** Class pick
#==============================================================================
class Window_DFClassList < Window_Selectable
  attr_accessor :info_window
  def initialize(y, h)
    @data = DF::Character.career_classes
    super(0, y, 180, h)
    refresh
  end
  def item_max; @data.size; end
  def item; @data[index]; end
  def draw_item(i); draw_text(item_rect_for_text(i), @data[i][1]); end
  def update_help; @info_window.career = item[1] if @info_window && item; end
  def call_update_help; update_help if active; end
end

class Window_DFClassInfo < Window_Base
  def initialize(x, y, h)
    super(x, y, Graphics.width - x, h)
    @career = nil
  end

  def career=(name)
    return if @career == name
    @career = name
    refresh
  end

  def refresh
    contents.clear
    k = DF::Skills.career(@career)
    return unless k
    change_color(normal_color)
    draw_text(0, 0, contents_width, line_height, @career)
    y = line_height
    lw = 100
    DF::Character.career_lines(k).each do |label, text|
      break if y >= contents_height
      change_color(system_color)
      draw_text(0, y, lw, line_height, label)
      change_color(normal_color)
      y = df_draw_wrapped(lw, y, contents_width - lw, text)
    end
  end
end

class Window_DFConfirm < Window_Command
  def initialize; @career = ""; super(0, 0); self.openness = 0; deactivate; end
  def window_width; 260; end
  def career=(name)
    @career = name
    refresh
    self.x = (Graphics.width - width) / 2
    self.y = (Graphics.height - height) / 2
  end
  def make_command_list
    add_command(sprintf(DF::CharacterConfig::PICK_CONFIRM[0], @career), :yes)
    add_command(DF::CharacterConfig::PICK_CONFIRM[1], :no)
  end
end

class Scene_DFClassPick < Scene_MenuBase
  def prepare(actor_id, can_cancel = false)
    @pick_actor = $game_actors[actor_id]
    @can_cancel = can_cancel
  end

  def start
    super
    @pick_actor ||= $game_party.leader
    @help = Window_Help.new(1)
    @help.set_text(sprintf(DF::CharacterConfig::PICK_HELP, @pick_actor.name))
    y = @help.height
    h = Graphics.height - y
    @list = Window_DFClassList.new(y, h)
    @info = Window_DFClassInfo.new(@list.width, y, h)
    @list.info_window = @info
    @list.set_handler(:ok, method(:on_list_ok))
    @list.set_handler(:cancel, method(:return_scene)) if @can_cancel
    cur = @list.instance_variable_get(:@data).index { |id, _| id == @pick_actor.class_id }
    @list.select(cur || 0)
    @list.activate
    @list.update_help
    @confirm = Window_DFConfirm.new
    @confirm.set_handler(:yes, method(:on_confirm_yes))
    @confirm.set_handler(:no, method(:on_confirm_no))
    @confirm.set_handler(:cancel, method(:on_confirm_no))
  end

  def on_list_ok
    @confirm.career = @list.item[1]
    @confirm.select(0)
    @confirm.open
    @confirm.activate
  end

  def on_confirm_yes
    DF::Character.apply_class(@pick_actor, @list.item[0])
    return_scene
  end

  def on_confirm_no
    @confirm.close
    @confirm.deactivate
    @list.activate
  end
end

class Game_Interpreter
  def df_choose_class(actor_id = nil, can_cancel = false)
    SceneManager.call(Scene_DFClassPick)
    SceneManager.scene.prepare(actor_id || $game_party.leader.id, can_cancel)
    Fiber.yield
  end
end

#==============================================================================
# ** Character sheet
#==============================================================================
class Window_DFCharHeader < Window_Base
  def initialize(actor)
    super(0, 0, Graphics.width, fitting_height(2))
    self.actor = actor
  end

  def actor=(a); @actor = a; refresh; end

  def refresh
    contents.clear
    a = @actor
    c = DF::CharacterConfig
    draw_actor_name(a, 0, 0, 200)
    change_color(normal_color)
    draw_text(200, 0, 160, line_height, a.class.name)
    draw_actor_level(a, 0, line_height)
    into, per = DF::Character.level_progress(a)
    draw_gauge(120, line_height, 240, into.to_f / per, tp_gauge_color1, tp_gauge_color2)
    change_color(system_color)
    draw_text(120, line_height, 240, line_height, c::LABELS[:next_level])
    change_color(normal_color)
    draw_text(120, line_height, 240, line_height, "#{into}/#{per}", 2)
    gx = contents_width - 220
    draw_actor_hp(a, gx, 0, 220)
    draw_actor_mp(a, gx, line_height, 220)
  end
end

class Window_DFCharPage < Window_Base
  attr_reader :page
  def initialize(y, actor)
    super(0, y, Graphics.width, Graphics.height - y)
    @page = 0
    @actor = actor
    refresh
  end

  def actor=(a); @actor = a; refresh; end
  def page=(p); @page = p % DF::CharacterConfig::PAGES.size; refresh; end

  def refresh
    contents.clear
    contents.font.size = Font.default_size
    draw_tabs
    @page == 0 ? draw_attributes : draw_skills
  end

  def draw_tabs
    pages = DF::CharacterConfig::PAGES
    w = contents_width / pages.size
    pages.each_with_index do |name, i|
      change_color(normal_color, i == @page)
      draw_text(i * w, 0, w, line_height, (i == @page ? "< #{name} >" : name), 1)
    end
  end

  def draw_attributes
    c = DF::CharacterConfig
    y0 = line_height + 8
    vals = DF::Character.attributes(@actor)
    c::ATTRS.each_with_index do |name, i|
      y = y0 + i * line_height
      change_color(system_color)
      draw_text(0, y, 160, line_height, name)
      change_color(normal_color)
      draw_text(160, y, 50, line_height, vals[i].to_s, 2)
    end
    x = 260
    w = contents_width - x
    change_color(system_color)
    draw_text(x, y0, w, line_height, c::LABELS[:guilds])
    y = y0 + line_height
    change_color(normal_color)
    guilds = $game_party.df_guilds.keys
    if guilds.empty?
      draw_text(x, y, w, line_height, c::NO_GUILDS)
      y += line_height
    end
    f = DF::Factions
    guilds.each do |g|
      draw_text(x, y, w, line_height, f.name(g))
      draw_text(x + 16, y + line_height, w - 16, line_height, "#{f.title(g)}, rep #{f.rep(g)}")
      y += line_height * 2
    end
    y += line_height / 2
    change_color(system_color)
    draw_text(x, y, w, line_height, c::LABELS[:day])
    change_color(normal_color)
    draw_text(x + 60, y, w - 60, line_height, "#{DF.cal.day_count + 1}, #{DF.cal.date_string}")
  end

  def draw_skills
    c = DF::CharacterConfig
    a = @actor
    a.df_ready
    contents.font.size = 16   # 15 rows (3 headers + 12 skills) in the first column
    lh = 18
    groups = [a.df_primary, a.df_major, a.df_minor]
    misc = (0...DF::Skills::COUNT).to_a - groups.flatten
    col_w = contents_width / 3
    y0 = line_height + 4
    # column 1: primary, major, minor; columns 2-3: miscellaneous
    y = y0
    groups.each_with_index do |ids, g|
      y = draw_group(0, y, col_w - 12, c::SKILL_GROUPS[g], ids, lh) + 4
    end
    half = (misc.size + 1) / 2
    draw_group(col_w, y0, col_w - 12, c::SKILL_GROUPS[3], misc[0, half], lh)
    draw_group(col_w * 2, y0 + lh, col_w - 12, nil, misc[half..-1], lh)
  end

  def draw_group(x, y, w, title, ids, lh)
    if title
      change_color(system_color)
      draw_text(x, y, w, lh, title)
      y += lh
    end
    change_color(normal_color)
    ids.each do |i|
      draw_text(x + 8, y, w - 8, lh, DF::SkillConfig::NAMES[i])
      draw_text(x, y, w, lh, @actor.df_skills[i].to_s, 2)
      y += lh
    end
    y
  end
end

class Scene_DFCharacter < Scene_MenuBase
  def start
    super
    @header = Window_DFCharHeader.new(@actor)
    @page = Window_DFCharPage.new(@header.height, @actor)
  end

  def update
    super
    if Input.trigger?(:B)
      Sound.play_cancel
      return_scene
    elsif Input.trigger?(:LEFT) || Input.trigger?(:RIGHT)
      Sound.play_cursor
      @page.page += 1
    elsif Input.trigger?(:R)
      Sound.play_cursor
      next_actor
    elsif Input.trigger?(:L)
      Sound.play_cursor
      prev_actor
    end
  end

  def on_actor_change
    @header.actor = @actor
    @page.actor = @actor
  end
end

#==============================================================================
# ** Menu command (picks a party member like Status does)
#==============================================================================
if defined?(YEA::MENU)
  YEA::MENU::CUSTOM_COMMANDS[:df_character] = [DF::CharacterConfig::MENU_NAME, 0, 0, :command_personal]
  unless YEA::MENU::COMMANDS.include?(:df_character)
    i = YEA::MENU::COMMANDS.index(:status)
    if i && DF::CharacterConfig::REPLACE_STATUS
      YEA::MENU::COMMANDS[i] = :df_character
    else
      YEA::MENU::COMMANDS.insert(i ? i + 1 : 0, :df_character)
    end
  end
else
  class Window_MenuCommand
    alias df_character_add_main_commands add_main_commands
    def add_main_commands
      df_character_add_main_commands
      add_command(DF::CharacterConfig::MENU_NAME, :df_character, main_commands_enabled)
    end
  end
  class Scene_Menu
    alias df_character_create_command_window create_command_window
    def create_command_window
      df_character_create_command_window
      @command_window.set_handler(:df_character, method(:command_personal))
    end
  end
end

class Scene_Menu
  alias df_character_on_personal_ok on_personal_ok
  def on_personal_ok
    return SceneManager.call(Scene_DFCharacter) if @command_window.current_symbol == :df_character
    df_character_on_personal_ok
  end
end
