require "test_helper"

class Users::ChangelogTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @user.update!(welcome_seen_at: Time.current, last_seen_changelog: "2026-04-fresh-look")
    @user.headache_logs.in_progress.update_all(end_time: Time.current)
    sign_in @user
  end

  test "people are told once what changed" do
    get headache_logs_path
    assert_select "#changelogModal li", ChangelogEntry.current.points.size

    post settings_changelog_acknowledgement_path, params: { key: ChangelogEntry.current.key }
    get headache_logs_path
    assert_select "#changelogModal", 0
  end

  test "never during an attack" do
    @user.headache_logs.create!(start_time: 5.minutes.ago, intensity: 8)

    get headache_logs_path

    assert_select "#changelogModal", 0
  end

  test "someone new only gets the welcome" do
    @user.update!(welcome_seen_at: nil, last_seen_changelog: nil)

    post settings_welcome_acknowledgement_path
    get headache_logs_path

    assert_select "#welcomeModal", 0
    assert_select "#changelogModal", 0
  end

  test "the apps aren't told about the website's tabs" do
    get headache_logs_path, headers: { "User-Agent" => "ClusterHeadacheTracker; platform=ios; version=2.1.1; build=9; Hotwire Native iOS" }

    assert_select "#changelogModal li", ChangelogEntry.current.points.count { |point| !point.website_only }
  end
end
