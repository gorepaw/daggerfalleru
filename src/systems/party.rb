#==============================================================================
# ** Party: companions and hirelings  (Daggerfalleru)
#------------------------------------------------------------------------------
#  Yanfly Party System handles the battle party (4) and reserves. This adds:
#  - Story companions: join for free.          DF.join(actor_id)
#  - Hirelings: paid a daily wage in gold.      DF.hire(actor_id, wage)
#    The first day is paid on hiring (DF.hire returns false if you can't
#    afford it or already have MAX_HIRELINGS). After that, wages are charged
#    once per in-game day at midnight, for every day that passes (resting and
#    overworld travel included). A hireling you can't pay leaves the party.
#  - DF.dismiss(actor_id), DF.hired?(actor_id), DF.daily_wages
#  Hirelings join at the party leader's level (JOIN_AT_LEADER_LEVEL).
#  Messages show as map popups (the same line as skill-ups).
#==============================================================================

module DF
  module PartyConfig
    MAX_HIRELINGS        = 3
    JOIN_AT_LEADER_LEVEL = true
    MSG_HIRED     = "%s joins you for %d gold a day."
    MSG_JOINED    = "%s joins you."
    MSG_DISMISSED = "%s leaves the party."
    MSG_PAID      = "Paid %d gold in wages."
    MSG_UNPAID    = "%s leaves: you couldn't pay the wage."
  end

  module Party
    include PartyConfig

    def self.wages; $game_party.df_wages; end
    def self.hired?(actor_id); wages.key?(actor_id); end
    def self.daily_wages; wages.values.inject(0) { |s, w| s + w }; end

    def self.join(actor_id)
      return false if $game_party.members.any? { |a| a.id == actor_id }
      $game_party.add_actor(actor_id)
      DF::Skills.popup(sprintf(MSG_JOINED, $game_actors[actor_id].name))
      true
    end

    def self.hire(actor_id, wage)
      return false if hired?(actor_id) || wages.size >= MAX_HIRELINGS
      return false if $game_party.gold < wage
      return false if $game_party.all_members.any? { |a| a.id == actor_id }
      actor = $game_actors[actor_id]
      lead = $game_party.leader
      if JOIN_AT_LEADER_LEVEL && lead && lead.level > actor.level
        actor.change_level(lead.level, false)
        actor.df_reset_start_sum
      end
      $game_party.lose_gold(wage)
      wages[actor_id] = wage
      $game_party.add_actor(actor_id)
      DF::Skills.popup(sprintf(MSG_HIRED, actor.name, wage))
      true
    end

    def self.dismiss(actor_id, message = MSG_DISMISSED)
      wages.delete(actor_id)
      return false unless $game_party.all_members.any? { |a| a.id == actor_id }
      $game_party.remove_actor(actor_id)
      DF::Skills.popup(sprintf(message, $game_actors[actor_id].name)) if message
      true
    end

    # Charges `days` days of wages, cheapest hireling first; anyone who can't
    # be paid on a given day leaves.
    def self.pay_wages(days)
      return if days <= 0 || wages.empty?
      paid = 0
      days.times do
        wages.sort_by { |_, w| w }.each do |id, w|
          if $game_party.gold >= w
            $game_party.lose_gold(w)
            paid += w
          else
            dismiss(id, MSG_UNPAID)
          end
        end
      end
      DF::Skills.popup(sprintf(MSG_PAID, paid)) if paid > 0
    end
  end

  def self.join(actor_id);         Party.join(actor_id);          end
  def self.hire(actor_id, wage);   Party.hire(actor_id, wage);    end
  def self.dismiss(actor_id);      Party.dismiss(actor_id);       end
  def self.hired?(actor_id);       Party.hired?(actor_id);        end
  def self.daily_wages;            Party.daily_wages;             end
end

class Game_Party
  def df_wages; @df_wages ||= {}; end
end

class DF::Calendar
  alias df_party_advance advance
  def advance(minutes)
    day_before = abs_day
    df_party_advance(minutes)
    return unless $game_system && $game_system.df_calendar.equal?(self) && $game_party
    DF::Party.pay_wages(abs_day - day_before)
  end
end
