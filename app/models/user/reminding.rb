# Reminders go out at the hour the person picked, in the time zone their
# browser last reported.
module User::Reminding
  extend ActiveSupport::Concern

  included do
    has_many :reminders, dependent: :delete_all
    has_many :push_subscriptions, dependent: :delete_all

    validates :time_zone, inclusion: { in: ->(_) { TZInfo::Timezone.all_identifiers } }, allow_nil: true
  end

  # Turns a reminder off without a time
  def remind(kind, at:)
    if at.present?
      reminders.find_or_initialize_by(kind: kind).update(time_of_day: at)
    else
      reminders.where(kind: kind).delete_all
      true
    end
  end

  def reminder_at(kind)
    reminders.find { |reminder| reminder.kind == kind }&.time_of_day
  end

  def reminder_time_zone
    ActiveSupport::TimeZone[time_zone.to_s] || Time.zone
  end
end
