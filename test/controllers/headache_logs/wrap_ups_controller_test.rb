require "test_helper"

class HeadacheLogs::WrapUpsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @attack = headache_logs(:one)
    @attack.update!(start_time: 3.hours.ago, end_time: 3.hours.ago + 76.minutes)
    sign_in users(:one)
  end

  test "asks what helped and what set it off" do
    get headache_log_wrap_up_url(@attack)

    assert_response :success
    assert_select "h1", "Attack saved"
    assert_select "main", /1 h 16 min/
    assert_select "button", text: /Helped/
    assert_select "input[type=checkbox][value=Sleeping][checked]"
  end

  test "keeps the triggers picked and typed, and the notes" do
    patch headache_log_wrap_up_url(@attack), params: { headache_log: { trigger_list: [ "Sleeping", "Alcohol", "Heat" ], side: "left", notes: "Paced around" } }

    assert_redirected_to headache_logs_url
    assert_equal [ "Sleeping", "Alcohol", "Heat" ], @attack.reload.trigger_list
    assert_equal [ "left", "Paced around" ], [ @attack.side, @attack.notes ]
  end

  test "nothing picked leaves no trigger" do
    patch headache_log_wrap_up_url(@attack), params: { headache_log: { trigger_list: [ "" ], notes: "" } }

    assert_empty @attack.reload.trigger_list
  end

  test "someone else's attack isn't found" do
    get headache_log_wrap_up_url(headache_logs(:two))

    assert_response :not_found
  end
end
