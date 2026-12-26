require "test_helper"

# Hotwire Native applies every rule whose pattern matches a path, in order, so later
# rules override earlier ones. These tests resolve paths the same way.
class PathConfigurationTest < ActionDispatch::IntegrationTest
  %w[ ios_v2 android_v2 ].each do |configuration|
    test "#{configuration} opens log forms and the current attack as modals without pull to refresh" do
      [ "/headache_logs/new", "/headache_logs/12/edit", "/current_attack" ].each do |path|
        properties = resolve(configuration, path)

        assert_equal "modal", properties["context"], path
        assert_equal false, properties["pull_to_refresh_enabled"], path
      end
    end

    test "#{configuration} handles refresh and resume historical locations" do
      assert_equal({ "presentation" => "refresh", "historical_location" => true }, resolve(configuration, "/refresh_historical_location").slice("presentation", "historical_location"))
      assert_equal({ "presentation" => "none", "historical_location" => true }, resolve(configuration, "/resume_historical_location").slice("presentation", "historical_location"))
    end

    test "#{configuration} keeps tab roots in the default context" do
      [ "/headache_logs", "/charts", "/settings", "/feedback" ].each do |path|
        assert_equal "default", resolve(configuration, path)["context"], path
      end
    end

    test "#{configuration} is served" do
      get "/configurations/#{configuration}.json"

      assert_response :success
    end
  end

  # In Android 2.1.1, hotwire://fragment/web/modal is a bottom sheet, and the app crashes
  # as soon as a page in it sends a toolbar button (or a confirm) over the bridge.
  test "android_v2 renders every page in the full-screen fragment" do
    [ "/headache_logs/new", "/headache_logs/new?quick=1", "/headache_logs/12/edit", "/current_attack", "/medications/new",
      "/medication_doses/new", "/users/sign_in", "/users/sign_up", "/charts" ].each do |path|
      assert_equal "hotwire://fragment/web", resolve("android_v2", path)["uri"], path
    end
  end

  test "configurations are revalidated so fixes reach installed apps" do
    get "/configurations/android_v2.json"

    assert_equal "no-cache", response.headers["cache-control"]
  end

  test "ios_v2 presents log forms and the current attack as page sheets" do
    assert_equal "page_sheet", resolve("ios_v2", "/headache_logs/new")["modal_style"]
    assert_equal "page_sheet", resolve("ios_v2", "/current_attack")["modal_style"]
  end

  private
    def resolve(configuration, path)
      rules(configuration).select { |rule| rule["patterns"].any? { |pattern| path.match?(Regexp.new(pattern)) } }
        .reduce({}) { |properties, rule| properties.merge(rule["properties"]) }
    end

    def rules(configuration)
      JSON.parse(Rails.root.join("public/configurations/#{configuration}.json").read)["rules"]
    end
end
