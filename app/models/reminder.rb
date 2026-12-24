# A daily nudge someone asked for in Account, at an hour of their own day. It
# goes to every browser they allowed it in (PushSubscription), and only when
# there's something to be reminded of.
class Reminder < ApplicationRecord
  HOURS = { "preventives" => [ *5..12, *18..23 ], "check_in" => 17..23 }.freeze
  KINDS = HOURS.keys.freeze
  WINDOW = 1.hour

  belongs_to :user

  enum :kind, KINDS.index_by(&:itself), validate: true

  validates :time_of_day, inclusion: { in: ->(reminder) { times_for(reminder.kind) } }

  scope :allowed, -> { joins(:user).where.not(users: { consented_at: nil }) }

  class << self
    def times_for(kind)
      HOURS.fetch(kind, []).map { |hour| format("%02d:00", hour) }
    end

    def deliver_due
      allowed.includes(:user).find_each { |reminder| reminder.deliver if reminder.due? }
    end
  end

  # A reminder that couldn't go out in its hour is skipped rather than sent late.
  def due?
    last_sent_on != now.to_date && now.between?(now.change(hour: time_of_day.to_i), now.change(hour: time_of_day.to_i) + WINDOW)
  end

  def deliver
    update!(last_sent_on: now.to_date)

    if needed?
      user.push_subscriptions.each { |subscription| subscription.push(kind) }
    end
  end

  def needed?
    Current.set(time_zone: user.reminder_time_zone) do
      preventives? ? user.medications.active.preventive.any?(&:due?) : unanswered_in_cycle?
    end
  end

  private
    def now
      Time.current.in_time_zone(user.reminder_time_zone)
    end

    def unanswered_in_cycle?
      logs = user.headache_logs

      logs.where(start_time: Current.today.all_day).none? && HeadacheLog::Cycles.new(logs, today: Current.today).current_cycle.present?
    end
end
