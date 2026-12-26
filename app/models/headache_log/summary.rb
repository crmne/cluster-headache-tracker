# The top of Logs: how long since the last attack, where the cycle stands, and
# how many attacks this week, month and year.
class HeadacheLog::Summary
  def initialize(headache_logs, today: Current.today)
    @cycles = HeadacheLog::Cycles.new(headache_logs, today: today)
    @start_dates = headache_logs.pluck(:start_time).map(&:to_date)
    @today = today
  end

  def any? = @start_dates.any?
  def cycle = @cycles.last

  def days_since_last_attack
    [ (@today - @cycles.last_attack_day).to_i, 0 ].max
  end

  def day_of_cycle
    (@today - cycle.start_on).to_i + 1 if cycle&.ongoing?
  end

  def this_week = attacks_since(@today.beginning_of_week)
  def this_month = attacks_since(@today.beginning_of_month)
  def this_year = attacks_since(@today.beginning_of_year)

  private
    def attacks_since(date)
      @start_dates.count { |start_date| start_date >= date }
    end
end
