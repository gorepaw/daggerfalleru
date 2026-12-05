#==============================================================================
# ** Custom Title Screen  (Daggerfalleru)
#    Starfield background with gold title text. Overrides the default
#    Scene_Title so we don't need title screen images.
#==============================================================================

class Scene_Title < Scene_Base
  def start
    super
    SceneManager.clear
    Graphics.freeze
    create_background
    create_foreground
    create_command_window
    play_title_music
  end

  def pre_terminate
    super
    close_command_window
  end

  def terminate
    super
    dispose_background
    dispose_foreground
  end

  def update
    super
    update_twinkle
  end

  #--- starfield background ---------------------------------------------------

  def create_background
    @twinkle = []
    @bg = Sprite.new
    @bg.bitmap = make_starfield
  end

  def make_starfield
    w, h = Graphics.width, Graphics.height
    bmp = Bitmap.new(w, h)
    (0...h).each do |y|
      t = 1.0 - y.to_f / h
      r = (10 * t).to_i
      g = (14 * t).to_i
      b = (36 * t).to_i
      bmp.fill_rect(0, y, w, 1, Color.new(r, g, b))
    end
    srand(42)
    180.times do
      sx = rand(w)
      sy = rand(h * 2 / 3)
      bright = 100 + rand(156)
      sz = rand(100) < 8 ? 2 : 1
      col = Color.new(bright, bright, [bright + 20, 255].min)
      bmp.fill_rect(sx, sy, sz, sz, col)
      @twinkle << [sx, sy, sz, bright] if rand(100) < 15
    end
    srand
    bmp
  end

  def update_twinkle
    return if @twinkle.empty?
    f = Graphics.frame_count
    bmp = @bg.bitmap
    @twinkle.each do |star|
      x, y, s, base = star
      b = base + (Math.sin(f * 0.03 + x) * 60).to_i
      b = [[b, 60].max, 255].min
      bmp.fill_rect(x, y, s, s, Color.new(b, b, [b + 20, 255].min))
    end
  end

  def dispose_background
    @bg.bitmap.dispose
    @bg.dispose
  end

  #--- foreground: title text -------------------------------------------------

  def create_foreground
    @fg = Sprite.new
    @fg.bitmap = Bitmap.new(Graphics.width, Graphics.height)
    draw_title_text
    draw_version_text
  end

  def draw_title_text
    bmp = @fg.bitmap
    bmp.font.size = 48
    bmp.font.bold = true
    bmp.font.color = Color.new(220, 190, 130)
    bmp.font.outline = true
    bmp.font.out_color = Color.new(0, 0, 0, 200)
    bmp.draw_text(0, 56, Graphics.width, 60, $data_system.game_title, 1)
    bmp.font.size = 18
    bmp.font.bold = false
    bmp.font.color = Color.new(160, 150, 130, 180)
    bmp.draw_text(0, 116, Graphics.width, 24, "A Daggerfall Demake", 1)
  end

  def draw_version_text
    bmp = @fg.bitmap
    bmp.font.size = 14
    bmp.font.bold = false
    bmp.font.color = Color.new(100, 100, 110, 160)
    bmp.font.outline = false
    bmp.draw_text(4, Graphics.height - 20, Graphics.width - 8, 18,
                  "Vertical Slice", 0)
  end

  def dispose_foreground
    @fg.bitmap.dispose
    @fg.dispose
  end

  #--- command window ---------------------------------------------------------

  def create_command_window
    @command_window = Window_TitleCommand.new
    @command_window.set_handler(:new_game, method(:command_new_game))
    @command_window.set_handler(:continue, method(:command_continue))
    @command_window.set_handler(:shutdown, method(:command_shutdown))
  end

  def close_command_window
    @command_window.close
    update until @command_window.close?
  end

  def command_new_game
    DataManager.setup_new_game
    close_command_window
    $game_map.autoplay
    SceneManager.goto(Scene_Map)
  end

  def command_continue
    close_command_window
    SceneManager.call(Scene_Load)
  end

  def command_shutdown
    close_command_window
    SceneManager.exit
  end

  def play_title_music
    $data_system.title_bgm.play
    RPG::BGS.stop
    RPG::ME.stop
  end
end
