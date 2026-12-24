module MedicationsHelper
  KIND_ICONS = { "abortive" => "bolt", "oxygen" => "cloud", "preventive" => "shield-check", "other" => "beaker" }.freeze
  SUGGESTED_MEDICATIONS = { "Oxygen" => "oxygen", "Sumatriptan" => "abortive", "Zolmitriptan" => "abortive" }.freeze

  # One prefilled dose per picker button: the medications taken for attacks
  # most recently first, then preventives (taken daily, they would otherwise
  # crowd out oxygen). Someone without medications yet gets the usual
  # cluster headache abortives to start from.
  def medication_picker_options(user)
    medications = user.medications.active.by_recent_use.to_a

    if medications.any?
      medications.partition { |medication| !medication.preventive? }.flatten.map do |medication|
        MedicationDose.new(medication: medication, amount: medication.default_dose, unit: medication.unit)
      end
    else
      SUGGESTED_MEDICATIONS.map do |name, kind|
        medication = Medication.new(name: name, kind: kind, unit: (Medication::OXYGEN_UNIT if kind == "oxygen"))
        MedicationDose.new(medication: medication, medication_name: name, medication_kind: kind, unit: medication.unit)
      end
    end
  end

  def medication_picker_template_id(dose)
    if dose.medication.persisted?
      dom_id(dose.medication, :dose_template)
    else
      "suggested_#{dose.medication.name.parameterize}_dose_template"
    end
  end

  def medication_dot(medication)
    tag.span aria: { hidden: true }, class: "inline-block size-2.5 shrink-0 rounded-full", style: "background-color: #{medication.display_color};"
  end

  # "Helped after 12 min", "No effect"
  def dose_outcome(dose)
    if dose.helped? && dose.minutes_to_relief
      t("medication_doses.outcome.helped_after", length: duration_label(dose.minutes_to_relief))
    elsif dose.effectiveness
      t("medication_doses.effectiveness.#{dose.effectiveness}")
    end
  end

  def medication_kind_icon(medication, **options)
    heroicon KIND_ICONS.fetch(medication.kind, "beaker"), variant: "mini", **options
  end

  def medication_schedule_label(medication)
    [ t("medications.frequencies.#{medication.frequency}"), medication.schedule_note ].compact_blank.join(" · ")
  end

  def medication_status(medication)
    if medication.daily? && medication.doses_per_day == 1
      medication.doses_taken_today.positive? ? t("medications.status.taken_once_today") : t("medications.status.due_in", count: 0)
    elsif medication.daily?
      t("medications.status.taken_today", taken: medication.doses_taken_today, expected: medication.doses_per_day)
    elsif next_due = medication.next_due_at
      days = (next_due.to_date - Date.current).to_i

      if days.negative?
        t("medications.status.overdue", count: -days)
      else
        t("medications.status.due_in", count: days)
      end
    end
  end

  RELIEF_CHOICES = [ 5, 10, 15, 20, 30, 45, 60 ].freeze

  # Quick answers for "how long until relief?", led by the time between
  # the dose and the end of the attack when that is known.
  def medication_relief_choices(dose)
    [ dose.minutes_until_attack_ended, *RELIEF_CHOICES ].compact.uniq
  end

  def dose_time(time)
    l(time, format: :medication_dose)
  end
end
