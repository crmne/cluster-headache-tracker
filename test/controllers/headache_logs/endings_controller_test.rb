require "test_helper"

class HeadacheLogs::EndingsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @attack = headache_logs(:one)
    @attack.update!(start_time: 2.days.ago.change(usec: 0), end_time: nil)
    sign_in users(:one)
  end

  test "a rough duration ends the attack" do
    post headache_log_ending_url(@attack), params: { minutes: 90 }

    assert_redirected_to headache_logs_url
    assert_equal @attack.start_time + 90.minutes, @attack.reload.end_time
  end

  test "any other duration is left to the form" do
    post headache_log_ending_url(@attack), params: { minutes: -5 }

    assert_redirected_to edit_headache_log_url(@attack)
    assert_nil @attack.reload.end_time
  end

  test "someone else's attack isn't found" do
    headache_logs(:two).update!(end_time: nil)

    post headache_log_ending_url(headache_logs(:two)), params: { minutes: 30 }

    assert_response :not_found
  end
end
