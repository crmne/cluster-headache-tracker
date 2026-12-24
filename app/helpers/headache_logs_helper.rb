module HeadacheLogsHelper
  # Interpolates from green (low) through yellow to red (high) on the 1-10 intensity scale.
  def intensity_color(intensity)
    return "hsl(142, 71%, 45%)" if intensity <= 3

    if intensity <= 6
      ratio = (intensity - 3) / 3.0
      "hsl(#{(142 - ratio * 97).round}, #{(71 + ratio * 22).round}%, #{(45 + ratio * 2).round}%)"
    else
      ratio = (intensity - 6) / 4.0
      "hsl(#{(45 * (1 - ratio)).round}, #{(93 - ratio * 9).round}%, #{(47 + ratio * 13).round}%)"
    end
  end

  def pain_badge(intensity, size: "size-12 text-xl")
    tag.span intensity, role: "img", aria: { label: t("headache_logs.row.pain", intensity: intensity) },
      class: [ "pain #{pain_class(intensity)} inline-flex shrink-0 items-center justify-center rounded-xl font-bold", size ]
  end

  def pain_class(intensity)
    case intensity
    when ..3 then "pain-mild"
    when 4..6 then "pain-moderate"
    when 7..8 then "pain-strong"
    else "pain-severe"
    end
  end

  # "47 min", "1 h 16 min", "2 h"
  def duration_label(minutes)
    hours, minutes = minutes.divmod(60)

    [ (t("durations.hours", count: hours) if hours.positive?), (t("durations.minutes", count: minutes) if minutes.positive? || hours.zero?) ].compact.join(" ")
  end

  # "This week", "December 14 to 20", "November 30 to December 6, 2025"
  def week_label(monday)
    if monday == Current.today.beginning_of_week
      t("headache_logs.weeks.this_week")
    else
      sunday = monday.end_of_week
      label = t("headache_logs.weeks.#{monday.month == sunday.month ? "within_month" : "across_months"}",
        first: monday.day, last: sunday.day, month: l(monday, format: "%B"), first_month: l(monday, format: "%B"), last_month: l(sunday, format: "%B"))

      sunday.year == Current.today.year ? label : t("headache_logs.weeks.with_year", week: label, year: sunday.year)
    end
  end

  def log_filter_periods(summary)
    { this_cycle: (summary.cycle.start_on if summary.day_of_cycle), last_30_days: Current.today - 29, this_year: Current.today.beginning_of_year }.compact
  end

  def report_periods(summary)
    { this_cycle: (summary.cycle.start_on if summary.day_of_cycle), last_3_months: Current.today - 3.months, this_year: Current.today.beginning_of_year }.compact
  end

  # "November 29 to December 24, 24 attacks"
  def report_coverage(filters, headache_logs)
    from = HeadacheLog.filter_date(filters[:start_time]) || headache_logs.minimum(:start_time)&.to_date || Current.today
    to = HeadacheLog.filter_date(filters[:end_time]) || Current.today

    t("share_links.show.coverage", from: day_label(from), to: day_label(to), attacks: t("headache_logs.weeks.attacks", count: headache_logs.count))
  end

  # What to offer for "What set it off?": theirs, or the usual ones for someone new
  def trigger_choices(headache_log)
    headache_log.trigger_list | (headache_log.user.common_triggers.presence || t("headache_logs.trigger_field.usual"))
  end

  # The field stays folded away for people who never fill it in
  def records_air_pressure?(headache_log)
    headache_log.barometric_pressure.present? || headache_log.errors.include?(:barometric_pressure) ||
      headache_log.user.headache_logs.recent_first.pick(:barometric_pressure).present?
  end

  def filtering_logs?
    params.values_at(:start_time, :end_time, :triggers, :medication).any?(&:present?)
  end

  def barometric_pressure_reading(headache_log)
    t "barometric_pressure.reading",
      pressure: number_with_precision(headache_log.barometric_pressure, precision: 1, strip_insignificant_zeros: true)
  end
end
