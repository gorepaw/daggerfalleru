#==============================================================================
# ** Skill-use progression  (Daggerfalleru)
#------------------------------------------------------------------------------
#  Daggerfall's leveling: skills improve by being used, and character level
#  comes from skill gains. Battle EXP does nothing.
#
#  - 35 skills, names in FALL.EXE order (that order is the skill id).
#  - Every party member has a career (DF::CAREERS, baked from CLASS*.CFG by
#    tools/bake_careers.py) giving 3 primary, 3 major and 6 minor skills.
#    Career = class note tag <career: Knight>, else a career with the class's
#    name, else DEFAULT_CAREER.
#  - Starting values: primary 28+0..3, major 18+0..3, minor 13+0..3, others 3..6.
#  - Using a skill tallies 1 use. At most every 6 game hours (RAISE_CHECK_MINUTES)
#    each skill with enough uses goes up by 1:
#      uses needed = floor(value * skill_mult * career_mult * 1.04^level * 2/5) + 1
#  - Level = floor((level_sum - starting_level_sum + 28) / 15), where
#    level_sum = primaries + majors minus the lowest major + the highest minor.
#    A new level-1 character reaches level 2 after +2, then each +15.
#  - Only one primary skill can pass 95 (one "mastery").
#
#  What tallies what
#    weapon hit (any physical skill)  weapon's skill + Critical Strike
#                                     (bows tally on every shot, hit or miss)
#    enemy physical attack on you     Dodging
#    magical skill                    note tag <df_skill: Destruction>, else
#                                     Restoration for healing, Destruction for damage
#    dashing on local maps            Running
#    buying or selling in a shop      Mercantile (party leader)
#    resting while hurt (DF.rest)     Medical
#    script calls                     DF.tally("Lockpicking"[, actor, amount])
#  Any skill/weapon note tag <df_skill: Name> overrides the defaults.
#==============================================================================

module DF
  module SkillConfig
    NAMES = ["Medical", "Etiquette", "Streetwise", "Jumping", "Orcish", "Harpy",
             "Giantish", "Dragonish", "Nymph", "Daedric", "Spriggan", "Centaurian",
             "Impish", "Lockpicking", "Mercantile", "Pickpocket", "Stealth",
             "Swimming", "Climbing", "Backstabbing", "Dodging", "Running",
             "Destruction", "Restoration", "Illusion", "Alteration", "Thaumaturgy",
             "Mysticism", "Short Blade", "Long Blade", "Hand-to-Hand", "Axe",
             "Blunt Weapon", "Archery", "Critical Strike"]
    # Per-skill advancement multiplier (higher = slower), same order as NAMES.
    ADVANCEMENT = [12, 1, 1, 5] + [15] * 9 +
                  [2, 1, 2, 2, 1, 2, 1, 4, 50, 1, 2, 1, 1, 2, 1, 2, 2, 2, 2, 2, 1, 8]

    START_OTHER   = [3, 6]          # inclusive ranges
    START_PRIMARY = [28, 31]
    START_MAJOR   = [18, 21]
    START_MINOR   = [13, 16]
    MAX_SKILL      = 100
    MASTERY_LIMIT  = 95
    LEVEL_OFFSET   = 28
    POINTS_PER_LEVEL = 15

    RAISE_CHECK_MINUTES = 360   # set 0 to check whenever time passes
    REFLEXES = 2                # Daggerfall "average" reflexes = no change

    DEFAULT_CAREER = "Warrior"

    # Weapon type name (System > Terms) -> skill. Unarmed uses UNARMED.
    WEAPON_TYPES = {
      "Axe" => "Axe", "Short Blade" => "Short Blade", "Long Blade" => "Long Blade",
      "Blunt" => "Blunt Weapon", "Staff" => "Blunt Weapon", "Bow" => "Archery",
    }
    UNARMED      = "Hand-to-Hand"
    BOW_SKILL    = "Archery"

    MSG_SKILL_UP = "%s: Your %s skill has improved."   # FALL.EXE text, plus the actor's name
    MSG_LEVEL_UP = "%s is now level %d."
  end

  module Skills
    include SkillConfig
    COUNT = NAMES.size

    def self.id(name)
      return name if name.is_a?(Integer)
      @ids ||= Hash[NAMES.each_with_index.map { |n, i| [n.downcase, i] }]
      @ids[name.to_s.strip.downcase]
    end

    def self.uses_needed(value, skill_id, career_mult, level)
      (value * ADVANCEMENT[skill_id] * career_mult * (1.04 ** level) * 2 / 5).floor + 1
    end

    def self.note_skill(obj)
      return nil unless obj && obj.respond_to?(:note) && obj.note =~ /<df_skill:\s*([^>]+)>/i
      id($1)
    end

    def self.career(name)
      DF::CAREERS[name] || DF::CAREERS.find { |k, _| k.downcase == name.to_s.downcase }.to_a[1]
    end

    def self.popup(text)
      ($game_temp.df_popups ||= []) << text if $game_temp
    end

    # Runs the 6-hour raise check for the whole party once the gate has passed.
    def self.on_time_passed
      return unless $game_party && $game_system
      now = DF.cal.total
      last = $game_party.df_last_raise_check || now
      $game_party.df_last_raise_check ||= now
      return if now - last <= RAISE_CHECK_MINUTES
      $game_party.df_last_raise_check = now
      $game_party.all_members.each { |a| a.df_raise_skills }
    end
  end

  # Script-call helpers
  def self.tally(skill, actor = nil, amount = 1)
    actor ||= $game_party.leader
    actor.df_tally(skill, amount) if actor
  end

  def self.skill(name, actor = nil)
    actor ||= $game_party.leader
    actor ? actor.df_skill(name) : 0
  end

  # Rest until a clock hour: injured members tally Medical per hour, then heal.
  def self.rest_until(hour, heal = true)
    before = DF.cal.total
    DF.cal.rest_until(hour)
    hours = (DF.cal.total - before) / 60
    $game_party.members.each do |a|
      a.df_tally("Medical", hours) if a.hp < a.mhp
      a.recover_all if heal
    end
    Skills.on_time_passed
  end
end

class Game_Temp
  attr_accessor :df_popups
end

class Game_Party
  attr_accessor :df_last_raise_check
end

class Game_Actor
  attr_reader :df_skills, :df_uses, :df_start_sum

  alias df_skills_setup setup
  def setup(actor_id)
    df_skills_setup(actor_id)
    df_init_skills
  end

  def df_career_name
    note = self.class.note.to_s
    return $1.strip if note =~ /<career:\s*([^>]+)>/i
    return self.class.name if DF::Skills.career(self.class.name)
    DF::SkillConfig::DEFAULT_CAREER
  end

  def df_career; DF::Skills.career(df_career_name) || {}; end
  def df_primary; df_career[:primary] || []; end
  def df_major;   df_career[:major]   || []; end
  def df_minor;   df_career[:minor]   || []; end

  def df_init_skills
    c = DF::SkillConfig
    roll = lambda { |r| r[0] + rand(r[1] - r[0] + 1) }
    @df_skills = Array.new(DF::Skills::COUNT) { roll.call(c::START_OTHER) }
    df_primary.each { |i| @df_skills[i] = roll.call(c::START_PRIMARY) }
    df_major.each   { |i| @df_skills[i] = roll.call(c::START_MAJOR) }
    df_minor.each   { |i| @df_skills[i] = roll.call(c::START_MINOR) }
    @df_uses = Array.new(DF::Skills::COUNT, 0)
    df_reset_start_sum
  end

  # Level 1: start = current sum (Daggerfall's new character). Higher starting
  # levels use Daggerfall Unity's estimate (halfway through the level).
  def df_reset_start_sum
    sum = df_level_sum
    c = DF::SkillConfig
    @df_start_sum = @level <= 1 ? sum : sum + c::LEVEL_OFFSET - ((@level + 0.5) * c::POINTS_PER_LEVEL).to_i
  end

  # Actors from saves made before this script get skills on first use.
  def df_ready; df_init_skills unless @df_skills; end

  def df_skill(name)
    df_ready
    i = DF::Skills.id(name)
    i ? @df_skills[i] : 0
  end

  def df_set_skill(name, value)
    df_ready
    i = DF::Skills.id(name)
    @df_skills[i] = [[value, 0].max, DF::SkillConfig::MAX_SKILL].min if i
  end

  def df_tally(name, amount = 1)
    df_ready
    i = DF::Skills.id(name)
    return unless i
    @df_uses[i] = [[@df_uses[i] + amount, 0].max, 20000].min
  end

  def df_level_sum
    sum = df_primary.inject(0) { |s, i| s + @df_skills[i] }
    majors = df_major.map { |i| @df_skills[i] }
    sum += majors.inject(0) { |s, v| s + v } - (majors.min || 0)
    sum + (df_minor.map { |i| @df_skills[i] }.max || 0)
  end

  def df_calc_level
    c = DF::SkillConfig
    (df_level_sum - @df_start_sum + c::LEVEL_OFFSET) / c::POINTS_PER_LEVEL
  end

  def df_mastered?
    df_primary.any? { |i| @df_skills[i] >= DF::SkillConfig::MAX_SKILL }
  end

  def df_raise_skills
    df_ready
    c = DF::SkillConfig
    reflex_mod = 0x10000 - ((c::REFLEXES - 2) << 13)
    mult = df_career[:advancement] || 1.0
    @df_uses.each_index do |i|
      value = @df_skills[i]
      need = DF::Skills.uses_needed(value, i, mult, @level)
      next if (@df_uses[i] * reflex_mod) >> 16 < need
      @df_uses[i] = 0
      next if value >= c::MAX_SKILL
      next if value >= c::MASTERY_LIMIT && df_mastered?
      @df_skills[i] = value + 1
      DF::Skills.popup(sprintf(c::MSG_SKILL_UP, name, c::NAMES[i]))
    end
    df_check_level_up
  end

  def df_check_level_up
    target = [df_calc_level, max_level].min
    return if target <= @level
    change_level(target, false)
    DF::Skills.popup(sprintf(DF::SkillConfig::MSG_LEVEL_UP, name, @level))
  end

  # Battle EXP doesn't level anyone; skills do.
  def gain_exp(exp); end

  # Skill used for a physical hit with the current weapon.
  def df_weapon_skill
    w = weapons[0]
    return DF::Skills.id(DF::SkillConfig::UNARMED) unless w
    DF::Skills.note_skill(w) ||
      DF::Skills.id(DF::SkillConfig::WEAPON_TYPES[$data_system.weapon_types[w.wtype_id]] ||
                    DF::SkillConfig::UNARMED)
  end

  def df_bow?
    df_weapon_skill == DF::Skills.id(DF::SkillConfig::BOW_SKILL)
  end
end

class Game_Battler
  # Magic: one tally per cast (also from menus).
  alias df_skills_use_item use_item
  def use_item(item)
    df_skills_use_item(item)
    return unless actor? && item.is_a?(RPG::Skill) && item.magical?
    id = DF::Skills.note_skill(item)
    id ||= DF::Skills.id("Restoration") if item.damage.recover?
    id ||= DF::Skills.id("Destruction") if item.damage.to_hp? || item.damage.to_mp?
    df_tally(id) if id
  end

  # Weapons, Critical Strike and Dodging: per target.
  alias df_skills_item_apply item_apply
  def item_apply(user, item)
    df_skills_item_apply(user, item)
    return unless item.is_a?(RPG::Skill) && item.physical?
    if user.actor?
      bow = user.df_bow?
      if @result.hit? || bow
        user.df_tally(DF::Skills.note_skill(item) || user.df_weapon_skill)
        user.df_tally("Critical Strike")
      end
    end
    df_tally("Dodging") if actor? && user.enemy?
  end
end

class Game_Player
  alias df_skills_increase_steps increase_steps
  def increase_steps
    df_skills_increase_steps
    if dash? && !$game_map.df_overworld?
      $game_party.members.each { |a| a.df_tally("Running") }
    end
  end
end

class Scene_Shop
  alias df_skills_do_buy do_buy
  def do_buy(number)
    df_skills_do_buy(number)
    DF.tally("Mercantile")
  end

  alias df_skills_do_sell do_sell
  def do_sell(number)
    df_skills_do_sell(number)
    DF.tally("Mercantile")
  end
end

class DF::Calendar
  alias df_skills_advance advance
  def advance(minutes)
    df_skills_advance(minutes)
    DF::Skills.on_time_passed if $game_system && $game_system.df_calendar.equal?(self)
  end
end

#--- Map popup: one line at the top, like Daggerfall's HUD messages ----------
class Window_DFPopup < Window_Base
  def initialize
    super(0, 0, Graphics.width, fitting_height(1))
    self.opacity = 0
    self.contents_opacity = 0
    @timer = 0
  end

  def update
    super
    if @timer > 0
      @timer -= 1
      self.contents_opacity = [@timer * 8, 255].min
    elsif $game_temp.df_popups && !$game_temp.df_popups.empty?
      contents.clear
      draw_text(0, 0, contents_width, line_height, $game_temp.df_popups.shift, 1)
      @timer = 150
    end
  end
end

class Scene_Map
  alias df_skills_create_all_windows create_all_windows
  def create_all_windows
    df_skills_create_all_windows
    @df_popup_window = Window_DFPopup.new
  end
end
