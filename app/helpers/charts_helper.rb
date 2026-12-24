module ChartsHelper
  Bar = Data.define(:label, :value, :title, :display)

  MOST_LABELS = 6

  def period_bars(charts)
    periods = charts.by_period
    label_every = periods.size.fdiv(MOST_LABELS).ceil

    periods.each_with_index.map do |period, index|
      chart_bar period.count,
        label: (l(period.start_on, format: charts.weekly? ? :day_and_short_month : "%b") if (index % label_every).zero?),
        title: charts.weekly? ? week_label(period.start_on) : l(period.start_on, format: "%B %Y")
    end
  end

  def time_of_day_bars(charts, hours_each)
    charts.by_time_of_day(hours_each).map do |hours|
      chart_bar hours.count,
        label: (hour_label(hours.start_hour) if (hours.start_hour % 6).zero?),
        title: t("charts.time_of_day.between", start: hour_label(hours.start_hour), end: hour_label(hours.end_hour))
    end
  end

  def length_bars(charts)
    charts.by_length.map { |length, count| chart_bar count, label: t("charts.lengths.#{length}") }
  end

  def side_tallies(charts)
    charts.sides.map { |side, count| HeadacheLog::Charts::Tally.new(name: t("headache_logs.side_field.#{side}"), count: count) }
  end

  def pressure_bars(charts)
    bands = charts.by_pressure
    label_every = bands.size.fdiv(MOST_LABELS).ceil

    bands.each_with_index.map do |(band, count), index|
      chart_bar count, label: (band if (index % label_every).zero?), title: "#{band}–#{band + HeadacheLog::PRESSURE_BAND_WIDTH} hPa"
    end
  end

  def adherence_bars(insights)
    weeks = insights.adherence_by_week
    label_every = weeks.size.fdiv(MOST_LABELS).ceil

    weeks.each_with_index.map do |week, index|
      monday = Date.parse(week[:x])
      chart_bar week[:adherence].to_i, label: (l(monday, format: :day_and_short_month) if (index % label_every).zero?), title: week_label(monday),
        display: t("medications.insights.percentage", value: week[:adherence].to_i)
    end
  end

  # What the chart shows, for people who hear it instead of seeing it
  def bars_description(heading, bars)
    "#{heading}. #{bars.reject { |bar| bar.value.zero? }.map { |bar| "#{bar.title}: #{bar.display}" }.join(", ")}"
  end

  # "1 AM" or "1:00", in the person's own clock
  def hour_label(hour)
    l(Time.utc(2000, 1, 1, hour), format: current_time_format == "12h" ? "%-I %p" : "%-H:00")
  end

  def share_of(count, total)
    (count * 100.0 / total).round if total.positive?
  end

  def treatment_details(summary)
    [
      t("medications.insights.doses", count: summary.doses_count),
      (t("medications.insights.severe", helped: summary.severe_helped_count, count: summary.severe_rated_count) if summary.severe_rated_count.positive?),
      (t("medications.insights.relief", length: duration_label(summary.average_minutes_to_relief)) if summary.average_minutes_to_relief),
      *summary.dates&.map { |date| l(date, format: :medication_date) }
    ].compact.join(" · ")
  end

  private
    def chart_bar(value, label:, title: label, display: value.to_s)
      Bar.new(label: label, value: value, title: title, display: display)
    end
end
