require "test_helper"

class ShadowsControllerTest < ActionDispatch::IntegrationTest
  include ActionView::RecordIdentifier

  setup do
    @user = users(:one)
    sign_in @user
  end

  test "one tap notes a shadow now, without starting an attack" do
    get current_attack_url
    assert_select "form[action='#{shadows_path}'] button", text: "It's only a shadow"

    travel_to Time.utc(2026, 12, 20, 14, 30) do
      assert_no_difference -> { @user.headache_logs.count } do
        assert_difference -> { @user.shadows.count } do
          post shadows_url
        end
      end
    end

    assert_redirected_to headache_logs_url
    assert_equal Date.new(2026, 12, 20), @user.shadows.last.noticed_at.to_date
    assert_nil @user.current_attack
  end

  test "shadows are listed among the attacks but never counted as one" do
    before = [ HeadacheLog::Summary.new(@user.headache_logs).this_year, @user.widget_status ]
    shadow = @user.shadows.create!

    get headache_logs_url
    assert_select "#headache_logs ##{dom_id(shadow)}", text: /Shadow/
    assert_equal before, [ HeadacheLog::Summary.new(@user.headache_logs).this_year, @user.widget_status ]

    get timeline_url
    assert_select "#timeline ##{dom_id(shadow, :timeline)}"

    get charts_url(period: "all")
    assert_select "#shadows_fact dd", text: "1"
  end

  test "filters by date apply to shadows, and other filters leave them out" do
    old = @user.shadows.create!(noticed_at: 10.days.ago)
    recent = @user.shadows.create!(noticed_at: 1.day.ago)

    get headache_logs_url(start_time: 3.days.ago.to_date)
    assert_select "##{dom_id(recent)}"
    assert_select "##{dom_id(old)}", count: 0

    get headache_logs_url(triggers: "stress")
    assert_select "##{dom_id(recent)}", count: 0
  end

  test "changes when it was, and deletes it" do
    shadow = @user.shadows.create!

    get edit_shadow_url(shadow)
    assert_response :success

    patch shadow_url(shadow), params: { shadow: { noticed_at: "2026-12-01T09:15" } }
    assert_redirected_to headache_logs_url
    assert_equal Time.utc(2026, 12, 1, 9, 15), shadow.reload.noticed_at

    patch shadow_url(shadow), params: { shadow: { noticed_at: "" } }
    assert_response :unprocessable_entity

    delete shadow_url(shadow)
    assert_redirected_to headache_logs_url
    assert_not Shadow.exists?(shadow.id)
  end

  test "can't touch another person's shadow" do
    shadow = users(:two).shadows.create!

    get headache_logs_url
    get edit_shadow_url(shadow)
    assert_response :not_found

    delete shadow_url(shadow)
    assert_response :not_found
    assert Shadow.exists?(shadow.id)
  end

  test "they're in the doctor's report, and can be exported" do
    @user.shadows.create!(noticed_at: Time.utc(2026, 12, 1, 9, 15))
    token = @user.share_tokens.create!

    get shadow_export_url(format: :csv)
    assert_equal "noticed_at\n2026-12-01 09:15:00\n", response.body

    sign_out @user
    get shared_logs_url(token: token.token)
    assert_select "#shadows_fact dd", text: "1"

    get shared_logs_url(token: token.token, format: :pdf)
    assert_equal "application/pdf", response.media_type
  end
end
