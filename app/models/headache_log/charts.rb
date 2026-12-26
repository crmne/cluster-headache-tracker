# What the charts draw from a set of attacks: how many each week, when in the
# day, how long, how bad, after which triggers. Takes saved attacks or the
# unsaved ones of the sample report.
class HeadacheLog::Charts
  WEEKLY_UP_TO = 26.weeks
  FIRST_HOUR = 12 # Days are drawn from noon to noon, so the night stays in one piece
  BUSY_HOURS = 4
  LENGTHS = { under_30: 0...30, under_60: 30...60, under_90: 60...90, over_90: 90.. }.freeze
  MOST_TRIGGERS = 5

  Period = Data.define(:start_on, :count)
  Hours = Data.define(:start_hour, :length, :count) do
    def end_hour = (start_hour + length) % 24
  end
  Dot = Data.define(:headache_log, :position)
  Tally = Data.define(:name, :count)

  attr_reader :from, :to

  def initialize(headache_logs, from: nil, to: nil, today: Current.today)
    @headache_logs = headache_logs.to_a.sort_by(&:start_time)
    @from = from || start_dates.first || today
    @to = [ to || today, @from ].max
  end

  def any? = @headache_logs.any?
  def attacks = @headache_logs.size
  def attack_days = start_dates.uniq.size
  def days = (to - from).to_i + 1

  def average_pain
    @headache_logs.sum(&:intensity).fdiv(attacks).round(1) if any?
  end

  def average_length
    lengths.sum.fdiv(lengths.size).round if lengths.any?
  end

  def weekly? = to - from <= WEEKLY_UP_TO.in_days

  # Attacks each week or, over longer periods, each month
  def by_period
    counts = start_dates.map { |date| beginning_of_period(date) }.tally

    periods.map { |start_on| Period.new(start_on: start_on, count: counts.fetch(start_on, 0)) }
  end

  def by_time_of_day(hours_each)
    counts = start_hours.map { |hour| (hour - FIRST_HOUR) % 24 / hours_each }.tally

    (24 / hours_each).times.map do |index|
      Hours.new(start_hour: (FIRST_HOUR + index * hours_each) % 24, length: hours_each, count: counts.fetch(index, 0))
    end
  end

  # The four hours most attacks started in, when at least half of them did
  def busiest_hours
    busiest = 24.times.map { |hour| Hours.new(start_hour: hour, length: BUSY_HOURS, count: start_hours.count { |start| (start - hour) % 24 < BUSY_HOURS }) }.max_by(&:count)

    busiest if attacks >= 5 && busiest.count * 2 >= attacks
  end

  def by_length
    LENGTHS.transform_values { |range| lengths.count { |minutes| range.cover?(minutes) } } if lengths.any?
  end

  # Every attack by how far through the period it started, from 0 to 1
  def dots
    @headache_logs.map { |log| Dot.new(headache_log: log, position: (log.start_time - from.beginning_of_day).fdiv(days.days).clamp(0, 1)) }
  end

  def triggers
    named = @headache_logs.flat_map { |log| log.trigger_list.uniq(&:downcase) }.group_by(&:downcase)

    named.values.map { |names| Tally.new(name: names.first.upcase_first, count: names.size) }.sort_by { |trigger| -trigger.count }.first(MOST_TRIGGERS)
  end

  # Attacks by the side of the head, for those logged with one
  def sides
    counts = @headache_logs.filter_map(&:side).tally

    HeadacheLog::SIDES.filter_map { |side| [ side, counts[side] ] if counts[side] }.sort_by { |_, count| -count }.to_h
  end

  def medications
    @headache_logs.flat_map(&:medication_names).tally.map { |name, count| Tally.new(name: name.upcase_first, count: count) }.sort_by { |medication| -medication.count }
  end

  # Attacks in each 5 hPa of air pressure, for those logged with a reading
  def by_pressure
    counts = @headache_logs.filter_map(&:barometric_pressure).map { |pressure| (pressure / HeadacheLog::PRESSURE_BAND_WIDTH).floor * HeadacheLog::PRESSURE_BAND_WIDTH }.tally

    if counts.any?
      (counts.keys.min..counts.keys.max).step(HeadacheLog::PRESSURE_BAND_WIDTH).to_h { |band| [ band, counts.fetch(band, 0) ] }
    end
  end

  private
    def start_dates
      @start_dates ||= @headache_logs.map { |log| log.start_time.to_date }
    end

    def start_hours
      @start_hours ||= @headache_logs.map { |log| log.start_time.hour }
    end

    def lengths
      @lengths ||= @headache_logs.filter_map(&:duration_in_minutes)
    end

    def periods
      [ beginning_of_period(from) ].tap do |periods|
        periods << following(periods.last) while following(periods.last) <= to
      end
    end

    def beginning_of_period(date) = weekly? ? date.beginning_of_week : date.beginning_of_month
    def following(date) = weekly? ? date + 7 : date.next_month
end
