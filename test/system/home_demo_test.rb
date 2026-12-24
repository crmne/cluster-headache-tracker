require "application_system_test_case"

class HomeDemoTest < ApplicationSystemTestCase
  test "trying the attack screen without an account" do
    visit root_url

    within "[data-controller=demo]" do
      click_button "Pain 6 out of 10"
      assert_selector "[role=timer]", text: /\A0:0\d\z/
      assert_selector "button[aria-pressed=true]", text: "6"

      click_button "Pain 8 out of 10"
      click_button "Took oxygen"
      assert_no_difference -> { HeadacheLog.count } do
        click_button "End attack"
        assert_text "That’s an attack logged."
      end
      assert_selector ".pain", text: "8", count: 1
      assert_text "Oxygen"
      assert_link "Start for free", href: "/users/sign_up"

      click_button "Try again"
      assert_text "Try it: how bad is it?"
    end
  end
end
