require "test_helper"

class ReminderTest < ActiveSupport::TestCase
  include WebPushTestHelper

  setup do
    @user = users(:one)
    @user.update!(consented_at: Time.current, time_zone: "America/New_York", locale: "en")
    @user.headache_logs.destroy_all
    @user.medications.destroy_all
    @user.push_subscriptions.create!(browser_params(locale: "en"))
    @medication = @user.medications.create!(name: "Verapamil", kind: "preventive", frequency: "once_daily")
  end

  test "the preventive's reminder goes out at the person's own hour, once a day" do
    @user.remind("preventives", at: "08:00")

    assert_empty delivered_at("2026-12-24 07:55")
    assert_equal [ "Your reminder" ], delivered_at("2026-12-24 08:00").map { |sent| sent.message["title"] }
    assert_empty delivered_at("2026-12-24 08:10")
    assert_equal 1, delivered_at("2026-12-25 08:00").size
  end

  test "a reminder that missed its hour is skipped" do
    @user.remind("preventives", at: "08:00")

    assert_empty delivered_at("2026-12-24 09:30")
  end

  test "no reminder for a preventive already taken, or one without a schedule" do
    @user.remind("preventives", at: "08:00")
    @medication.doses.create!(user: @user, taken_at: Time.zone.parse("2026-12-24 07:30"))
    assert_empty delivered_at("2026-12-24 08:00")

    @medication.update!(frequency: "as_needed")
    assert_empty delivered_at("2026-12-25 08:00")
  end

  test "the evening question comes in a cycle, on days without an attack" do
    @user.remind("check_in", at: "20:00")
    assert_empty delivered_at("2026-12-20 20:00")

    [ 21, 22, 23 ].each { |day| @user.headache_logs.create!(start_time: Time.zone.parse("2026-12-#{day} 03:00"), end_time: Time.zone.parse("2026-12-#{day} 04:00"), intensity: 7) }

    assert_empty delivered_at("2026-12-23 20:00")
    assert_equal [ "How was today?" ], delivered_at("2026-12-24 20:00").map { |sent| sent.message["title"] }
  end

  test "nobody hears from us before consenting to health data" do
    @user.remind("preventives", at: "08:00")
    @user.update!(consented_at: nil)

    assert_empty delivered_at("2026-12-24 08:00")
  end

  test "what shows on a locked phone never mentions headaches, attacks or medications" do
    subscription = @user.push_subscriptions.sole

    I18n.available_locales.each do |locale|
      @user.update!(locale: locale)
      Reminder::KINDS.each do |kind|
        words = subscription.message_for(kind).values_at(:title, :body).join(" ")

        assert_no_match(/headache|attack|kopfschmerz|attacke|cefale|ataque|attacc|verapamil|medi[ck]|farmac/i, words)
      end
    end
  end

  test "it can be turned off and only takes its own hours" do
    assert @user.remind("preventives", at: "08:00")
    assert_not @user.remind("preventives", at: "03:17")
    assert_not @user.remind("check_in", at: "08:00")
    assert_not @user.remind("horoscope", at: "08:00")
    assert @user.remind("preventives", at: nil)
    assert_empty @user.reminders.reload
  end

  private
    def delivered_at(local_time)
      travel_to ActiveSupport::TimeZone["America/New_York"].parse(local_time) do
        record_pushes { Reminder.deliver_due }
      end
    end
end
