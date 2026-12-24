require "application_system_test_case"

class WebsiteTest < ApplicationSystemTestCase
  test "the menu's entry for the page you're on is readable" do
    visit faq_url

    entry = find("nav a[aria-current=page], .navbar a[aria-current=page]", text: "FAQ", match: :first)
    assert_equal "rgba(67, 56, 202, 1)", entry.style("color")["color"]
  end
end
