require "test_helper"

# The Android app floats its tabs and New log over a tab's first page, which
# leaves room for them under its last row.
class NativeTabPagesTest < ActionDispatch::IntegrationTest
  ANDROID = "ClusterHeadacheTracker; platform=android; version=2.5.0; build=20500; Hotwire Native Android; bridge-components: [button]"
  ANDROID_WITH_FEEDBACK_TAB = "ClusterHeadacheTracker; platform=android; version=2.1.1; build=20101; Hotwire Native Android; bridge-components: [button]"
  IOS = "ClusterHeadacheTracker; platform=ios; version=2.3.0; build=20300; Hotwire Native iOS; bridge-components: [button]"
  IOS_WITH_FEEDBACK_TAB = "ClusterHeadacheTracker; platform=ios; version=2.2.0; build=20200; Hotwire Native iOS; bridge-components: [button]"

  setup do
    sign_in users(:one)
  end

  test "tabs' first pages leave room for the floating toolbar in the Android app" do
    [ headache_logs_url, charts_url, medications_url, settings_url ].each do |url|
      get url, headers: { "User-Agent" => ANDROID }
      assert_select "main.pb-28", { count: 1 }, url
    end

    [ headache_logs_url, charts_url, settings_url, new_feedback_url ].each do |url|
      get url, headers: { "User-Agent" => ANDROID_WITH_FEEDBACK_TAB }
      # Feedback sends someone who already answered on to its thank-you page, a tab's first page too.
      follow_redirect!(headers: { "User-Agent" => ANDROID_WITH_FEEDBACK_TAB }) if response.redirect?
      assert_select "main.pb-28", { count: 1 }, url
    end
  end

  test "Medications is a tab in new apps and a button in Logs in earlier ones" do
    { ANDROID => 0, IOS => 0, ANDROID_WITH_FEEDBACK_TAB => 1, IOS_WITH_FEEDBACK_TAB => 1 }.each do |app, count|
      get headache_logs_url, headers: { "User-Agent" => app }
      assert_select "nav[aria-label=Medication] a[href='#{medications_path}']", { count: count }, app
    end
  end

  test "Feedback is in Account where it has no tab" do
    { ANDROID => 1, IOS => 1, ANDROID_WITH_FEEDBACK_TAB => 0, IOS_WITH_FEEDBACK_TAB => 0 }.each do |app, count|
      get settings_url, headers: { "User-Agent" => app }
      assert_select "#about_links a[href='#{feedback_path}']", { count: count }, app
    end
  end

  test "pages pushed on top, iOS, and the website don't" do
    [ new_headache_log_url, new_feedback_url ].each do |url|
      get url, headers: { "User-Agent" => ANDROID }
      follow_redirect!(headers: { "User-Agent" => ANDROID }) if response.redirect?
      assert_select "main.pb-28", { count: 0 }, url
    end

    get headache_logs_url, headers: { "User-Agent" => IOS }
    assert_select "main.pb-28", count: 0

    get headache_logs_url
    assert_select "main.pb-28", count: 0
  end

  test "the Android app gets no New button in its bar: New log floats beside the tabs" do
    [ headache_logs_url, charts_url ].each do |url|
      get url, headers: { "User-Agent" => ANDROID }
      assert_equal 0, css_select("[data-controller='bridge--button'][href='#{current_attack_path}']").size, url

      get url, headers: { "User-Agent" => IOS }
      assert_equal 1, css_select("[data-controller='bridge--button'][href='#{current_attack_path}']").size, url
    end
  end
end
