require "application_system_test_case"

class ChartsTest < ApplicationSystemTestCase
  setup do
    @user = users(:one)
    sign_in @user
  end

  test "looking at the time of day in finer or coarser bars" do
    visit charts_url

    within "#time_of_day_chart" do
      assert_selector "[data-hours-each='2']"
      assert_no_selector "[data-hours-each='1']"

      find("label", text: "1 h").click
      assert_selector "[data-hours-each='1']"
      assert_no_selector "[data-hours-each='2']"
    end
  end

  test "reading the charts in German with a 24-hour clock" do
    @user.update!(locale: "de")
    visit charts_url

    within "#time_of_day_chart" do
      assert_text "Tageszeit"
      assert_text "18:00"
    end
  end
end
