require "test_helper"

class CurrentAttacks::PainReadingsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in @user
    post current_attack_url, params: { intensity: 5 }
    @attack = @user.current_attack
  end

  test "the pain level changes as the attack goes on, and the log keeps the worst" do
    post current_attack_pain_readings_url, params: { intensity: 9 }
    post current_attack_pain_readings_url, params: { intensity: 4 }

    assert_redirected_to current_attack_url
    assert_equal [ 5, 9, 4 ], @attack.pain_readings.map(&:intensity)
    assert_equal 9, @attack.reload.intensity

    follow_redirect!
    assert_select "#pain_now button[aria-pressed=true]", "4"
  end

  test "a level off the scale changes nothing" do
    assert_no_difference -> { PainReading.count } do
      post current_attack_pain_readings_url, params: { intensity: 11 }
    end

    assert_equal "Choose a pain level from 1 to 10.", flash[:alert]
    assert_equal 5, @attack.reload.intensity
  end

  test "without an attack in progress there is nothing to rate" do
    @user.end_current_attack

    assert_no_difference -> { PainReading.count } do
      post current_attack_pain_readings_url, params: { intensity: 3 }
    end

    assert_equal "No attack in progress.", flash[:alert]
  end
end
