module RemindersHelper
  # "8:00 AM", for a time kept as "08:00"
  def reminder_time_label(time_of_day)
    format_time Time.zone.parse("2000-01-01 #{time_of_day}")
  end
end
