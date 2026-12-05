#==============================================================================
# ** Character Creation  (Daggerfalleru)
#    Three-phase scene: name -> class -> summary -> begin.
#    Called from Scene_Title on New Game, before the map loads.
#==============================================================================

class Window_DFCharSummary < Window_Base
  def initialize(y, actor)
    cmd_h = 1 * 24 + 12 * 2   # fitting_height(1) without allocating a window
    h = Graphics.height - y - cmd_h
    super(0, y, Graphics.width, h)
    @actor = actor
    refresh
  end

  def refresh
    contents.clear
    @actor.df_ready
    c = DF::CharacterConfig
    vals = DF::Character.attributes(@actor)
    contents.font.size = 18
    lh = 20

    y = 0
    change_color(system_color)
    draw_text(0, y, 180, lh, "Attributes")
    y += lh
    c::ATTRS.each_with_index do |name, i|
      change_color(system_color)
      draw_text(8, y, 110, lh, name)
      change_color(normal_color)
      draw_text(118, y, 40, lh, vals[i].to_s, 2)
      y += lh
    end
    y += lh / 2
    cname = (@actor.class.note =~ /<career:\s*([^>]+)>/i) ? $1.strip : @actor.class.name
    k = DF::Skills.career(cname)
    if k
      change_color(system_color)
      draw_text(8, y, 100, lh, "HP/level")
      change_color(normal_color)
      draw_text(108, y, 50, lh, k[:hp_per_level].to_s, 2)
      y += lh
      change_color(system_color)
      draw_text(8, y, 100, lh, "Advancement")
      change_color(normal_color)
      draw_text(108, y, 50, lh, "x#{k[:advancement]}", 2)
    end

    x = 200
    w = contents_width - x
    y = 0
    groups = [@actor.df_primary, @actor.df_major, @actor.df_minor]
    labels = [c::LABELS[:primary], c::LABELS[:major], c::LABELS[:minor]]
    groups.each_with_index do |ids, g|
      change_color(system_color)
      draw_text(x, y, w, lh, labels[g])
      y += lh
      change_color(normal_color)
      ids.each do |i|
        draw_text(x + 8, y, w - 60, lh, DF::SkillConfig::NAMES[i])
        draw_text(x, y, w - 8, lh, @actor.df_skills[i].to_s, 2)
        y += lh
      end
      y += 4
    end
  end
end

class Window_DFBeginCommand < Window_HorzCommand
  def initialize
    super(0, Graphics.height - fitting_height(1))
  end
  def window_width; Graphics.width; end
  def col_max; 2; end
  def make_command_list
    add_command("Begin your journey", :begin)
    add_command("Start over", :redo)
  end
end

#==============================================================================
# ** Scene_DFCharGen
#==============================================================================
class Scene_DFCharGen < Scene_Base
  def start
    super
    @actor = $game_party.leader
    create_bg
    @windows = []
    start_phase(:name)
  end

  def terminate
    super
    dispose_bg
  end

  def update
    super
    update_twinkle
  end

  #--- starfield background ---------------------------------------------------

  def create_bg
    @twinkle = []
    @bg = Sprite.new
    w, h = Graphics.width, Graphics.height
    bmp = Bitmap.new(w, h)
    (0...h).each do |y|
      t = 1.0 - y.to_f / h
      bmp.fill_rect(0, y, w, 1,
        Color.new((10 * t).to_i, (14 * t).to_i, (36 * t).to_i))
    end
    srand(99)
    120.times do
      sx = rand(w)
      sy = rand(h * 2 / 3)
      b = 80 + rand(100)
      bmp.fill_rect(sx, sy, 1, 1, Color.new(b, b, [b + 15, 255].min))
      @twinkle << [sx, sy, b] if rand(100) < 20
    end
    srand
    @bg.bitmap = bmp
  end

  def update_twinkle
    return if @twinkle.empty?
    f = Graphics.frame_count
    bmp = @bg.bitmap
    @twinkle.each do |star|
      x, y, base = star
      b = base + (Math.sin(f * 0.04 + x) * 50).to_i
      b = [[b, 50].max, 255].min
      bmp.fill_rect(x, y, 1, 1, Color.new(b, b, [b + 15, 255].min))
    end
  end

  def dispose_bg
    @bg.bitmap.dispose
    @bg.dispose
  end

  #--- phase management -------------------------------------------------------

  def start_phase(phase)
    clear_windows
    @phase = phase
    case phase
    when :name    then build_name
    when :class   then build_class
    when :summary then build_summary
    end
  end

  def clear_windows
    @windows.each { |w| w.dispose unless w.disposed? } if @windows
    @windows = []
  end

  def track(window)
    @windows << window
    window
  end

  #--- Phase 0: name ----------------------------------------------------------

  def build_name
    @name_edit = track(Window_NameEdit.new(@actor, 12))
    @name_input = track(Window_NameInput.new(@name_edit))
    @name_input.set_handler(:ok, method(:on_name_ok))
  end

  def on_name_ok
    @actor.name = @name_edit.name
    start_phase(:class)
  end

  #--- Phase 1: class ---------------------------------------------------------

  def build_class
    @help = track(Window_Help.new(1))
    @help.set_text(sprintf(DF::CharacterConfig::PICK_HELP, @actor.name))
    y = @help.height
    h = Graphics.height - y
    @class_list = track(Window_DFClassList.new(y, h))
    @class_info = track(Window_DFClassInfo.new(@class_list.width, y, h))
    @class_list.info_window = @class_info
    @class_list.set_handler(:ok, method(:on_class_ok))
    @class_list.set_handler(:cancel, method(:on_class_cancel))
    @class_list.activate
    @class_list.select(0)
    @class_list.update_help
    @cls_confirm = track(Window_DFConfirm.new)
    @cls_confirm.set_handler(:yes, method(:on_cls_yes))
    @cls_confirm.set_handler(:no, method(:on_cls_no))
    @cls_confirm.set_handler(:cancel, method(:on_cls_no))
  end

  def on_class_ok
    @cls_confirm.career = @class_list.item[1]
    @cls_confirm.select(0)
    @cls_confirm.open
    @cls_confirm.activate
  end

  def on_cls_yes
    DF::Character.apply_class(@actor, @class_list.item[0])
    start_phase(:summary)
  end

  def on_cls_no
    @cls_confirm.close
    @cls_confirm.deactivate
    @class_list.activate
  end

  def on_class_cancel
    start_phase(:name)
  end

  #--- Phase 2: summary -------------------------------------------------------

  def build_summary
    @help = track(Window_Help.new(1))
    @help.set_text("#{@actor.name} the #{@actor.class.name}")
    @summary = track(Window_DFCharSummary.new(@help.height, @actor))
    @begin_cmd = track(Window_DFBeginCommand.new)
    @begin_cmd.set_handler(:begin, method(:on_begin))
    @begin_cmd.set_handler(:redo, method(:on_redo))
    @begin_cmd.set_handler(:cancel, method(:on_redo))
  end

  def on_begin
    fadeout_all
    $game_map.autoplay
    SceneManager.goto(Scene_Map)
  end

  def on_redo
    start_phase(:name)
  end
end
