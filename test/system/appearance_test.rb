require "application_system_test_case"

class AppearanceTest < ApplicationSystemTestCase
  setup do
    @user = users(:one)
    @user.update!(welcome_seen_at: Time.current, last_seen_changelog: ChangelogEntry.current.key)
    sign_in @user
  end

  test "dark stays dark from page to page, and ends with the account's session" do
    visit settings_url
    light = background_color

    find("summary", text: "Appearance").click
    click_button "Dark"
    assert_selector "html[data-theme=dark]"
    assert_not_equal light, background_color

    click_link "Charts", match: :first
    assert_current_path charts_path
    assert_selector "html[data-theme=dark]"

    visit settings_url
    click_button "Sign out"
    assert_selector "html:not([data-theme])"
    assert_equal light, background_color
  end

  private
    def background_color
      evaluate_script "getComputedStyle(document.body).backgroundColor"
    end
end
