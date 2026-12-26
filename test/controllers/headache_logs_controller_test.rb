require "test_helper"

class HeadacheLogsControllerTest < ActionDispatch::IntegrationTest
  include ActionView::RecordIdentifier

  setup do
    @user = users(:one)
    @headache_log = headache_logs(:one)
    sign_in @user
  end

  test "the question mark opens the questions page" do
    get headache_logs_url

    assert_select "nav a[href='#{faq_path}'][aria-label='Help and questions']"
  end

  test "should get index" do
    get headache_logs_url
    assert_response :success
    assert_select "title", /Headache Logs/  # Changed from h1 to title
    assert_select ".navbar-center", "Logs"
  end

  test "averages the intensity per attack, however many doses each one took" do
    headache_logs(:three).update!(intensity: 8)
    ShareToken.create!(user: @user)

    [ charts_url(period: "all"), headache_log_print_url, shared_logs_url(token: @user.current_share_token.token) ].each do |page|
      get page

      assert_response :success
      assert_select "#average_pain_fact dd", text: "6.5"
    end
  end

  test "counts the days since the last attack in the time zone the browser reports" do
    sign_in users(:carmine)
    log_attack_for users(:carmine), "2026-10-02 01:00"

    travel_to Time.utc(2026, 10, 2, 20, 0) do
      get headache_logs_url
      assert_select "#logs_summary_heading", text: "You had an attack today"

      cookies[:time_zone] = "Pacific/Auckland"
      get headache_logs_url
      assert_select "#logs_summary_heading", text: "1 day since your last attack"

      cookies[:time_zone] = "Not/AZone"
      get headache_logs_url
      assert_select "#logs_summary_heading", text: "You had an attack today"
    end
  end

  test "quick log shows the one-tap intensity pad" do
    get new_headache_log_url(quick: 1)

    assert_response :success
    assert_select ".navbar", /Quick log/
    assert_select "form#start_attack[action=?] button[name=intensity]", current_attack_path, count: 10
  end

  test "quick log shows the ongoing attack instead of starting another" do
    @headache_log.update!(end_time: nil)

    get new_headache_log_url(quick: 1)

    assert_response :success
    assert_select "#end_attack"
    assert_select "#start_attack", count: 0
  end

  test "should not find another user's headache log" do
    get edit_headache_log_url(headache_logs(:two))
    assert_response :not_found
  end

  test "edit keeps the end time of a finished headache" do
    get edit_headache_log_url(@headache_log)

    assert_select "input[name='headache_log[end_time]'][value=?]", @headache_log.end_time.strftime("%Y-%m-%dT%H:%M")
  end

  test "should show ongoing headaches alert" do
    @headache_log.update(end_time: nil)
    get headache_logs_url
    assert_select "#ongoing_headache_alert", /Attack in progress/
  end

  test "should generate share link" do
    assert_difference("ShareToken.count") do
      post share_link_url
    end
    assert_redirected_to share_link_url
    assert_equal "Your link is ready to share.", flash[:notice]
  end

  test "should expire share link" do
    ShareToken.destroy_all
    @user.share_tokens.create!
    assert_difference("ShareToken.count", -1) do
      delete share_link_url
    end
    assert_redirected_to share_link_url
    assert_equal "The link is off. Nobody can open it anymore.", flash[:notice]
  end

  test "should create a log with barometric pressure" do
    assert_difference("HeadacheLog.count") do
      post headache_logs_url, params: { headache_log: { start_time: "2024-03-01T08:00", intensity: 6, barometric_pressure: "1009.4" } }
    end

    assert_redirected_to headache_logs_url
    assert_equal BigDecimal("1009.4"), @user.headache_logs.recent_first.find_by!(start_time: Time.zone.parse("2024-03-01 08:00")).barometric_pressure
  end

  test "should create a log without barometric pressure" do
    assert_difference("HeadacheLog.count") do
      post headache_logs_url, params: { headache_log: { start_time: "2024-03-01T08:00", intensity: 6, barometric_pressure: "" } }
    end

    assert_nil @user.headache_logs.find_by!(start_time: Time.zone.parse("2024-03-01 08:00")).barometric_pressure
  end

  test "should reject implausible barometric pressure" do
    assert_no_difference("HeadacheLog.count") do
      post headache_logs_url, params: { headache_log: { start_time: "2024-03-01T08:00", intensity: 6, barometric_pressure: "29.92" } }
    end

    assert_response :unprocessable_entity
    assert_select ".alert-error", /Barometric pressure must be between 870 and 1085 hPa/
  end

  test "should update barometric pressure" do
    patch headache_log_url(@headache_log), params: { headache_log: { barometric_pressure: "998.7" } }

    assert_redirected_to headache_logs_url
    assert_equal BigDecimal("998.7"), @headache_log.reload.barometric_pressure
  end

  test "should show barometric pressure on the log and in the form" do
    get headache_log_url(@headache_log)
    assert_select "##{dom_id(@headache_log)}", /1008.5 hPa/

    get edit_headache_log_url(@headache_log)
    assert_select "input[name='headache_log[barometric_pressure]'][value='1008.5'][min='870'][max='1085']"
  end

  test "should show barometric pressure in the print report" do
    get headache_log_print_url
    assert_select "#headache_log_entries", /Air pressure:.*1008.5 hPa/m
    assert_select "#pressure_chart"
  end

  test "should export logs to CSV" do
    get headache_log_export_url(format: :csv)
    assert_response :success
    assert_equal "text/csv", @response.content_type
    assert_match /start_time,end_time,intensity,medication,triggers,notes/, response.body
  end

  test "should import logs from CSV" do
    file = fixture_file_upload("test/fixtures/files/sample_logs.csv", "text/csv")
    assert_difference("HeadacheLog.count", 3) do
      post headache_log_import_url, params: { file: file }
    end
    assert_redirected_to headache_logs_url
    assert_equal "Detected a Cluster Headache Tracker CSV. Imported 3 headache logs.", flash[:notice]

    log = @user.headache_logs.detect { |log| log.notes == "Morning attack" }
    assert_equal Time.zone.parse("2024-03-01 08:00:00"), log.start_time
    assert_equal Time.zone.parse("2024-03-01 10:30:00"), log.end_time
    assert_equal 7, log.intensity
    assert_equal "sumatriptan", log.medication
    assert_equal "Lack of sleep", log.triggers
  end

  test "should import barometric pressure from CSV and skip implausible readings" do
    assert_difference("HeadacheLog.count", 2) do
      import_csv <<~CSV
        start_time,end_time,intensity,medication,triggers,notes,barometric_pressure
        2024-03-01 08:00:00,2024-03-01 09:00:00,7,Oxygen,,Low pressure,998.3
        2024-03-02 08:00:00,2024-03-02 09:00:00,7,Oxygen,,Inches of mercury,29.92
        2024-03-03 08:00:00,2024-03-03 09:00:00,7,Oxygen,,No reading,
      CSV
    end

    assert_equal BigDecimal("998.3"), @user.headache_logs.detect { |log| log.notes == "Low pressure" }.barometric_pressure
    assert_nil @user.headache_logs.detect { |log| log.notes == "No reading" }.barometric_pressure
  end

  test "should round-trip logs through export and import unchanged" do
    @user.headache_logs.destroy_all
    @user.headache_logs.create!(
      start_time: Time.zone.parse("2024-03-01 08:00:00"),
      end_time: Time.zone.parse("2024-03-01 10:30:00"),
      intensity: 7,
      medication: "Sumatriptan",
      triggers: "Lack of sleep",
      notes: "Morning attack"
    )
    @user.headache_logs.create!(
      start_time: Time.zone.parse("2024-03-02 23:00:00"),
      intensity: 9,
      medication: "Oxygen, Verapamil",
      triggers: "Alcohol",
      barometric_pressure: 1002.4,
      side: "right"
    )

    get headache_log_export_url(format: :csv)
    exported_csv = response.body

    @user.headache_logs.destroy_all
    assert_difference("HeadacheLog.count", 2) do
      import_csv exported_csv
    end

    get headache_log_export_url(format: :csv)
    assert_equal exported_csv, response.body
  end

  test "should filter logs by date range" do
    get headache_logs_url, params: {
      start_time: Date.yesterday,
      end_time: Date.tomorrow
    }
    assert_response :success
  end

  test "should ignore date filters that aren't dates" do
    get headache_logs_url, params: { start_time: "notadate", end_time: "9" * 200 }

    assert_response :success
    assert_select "a[href=?]", headache_log_path(headache_logs(:one))
  end

  test "should filter logs by triggers" do
    get headache_logs_url, params: { triggers: "Sleeping" }
    assert_response :success
  end

  test "should filter logs by medication" do
    get headache_logs_url, params: { medication: "Sumatriptan" }
    assert_response :success
  end

  test "should create a log with photos" do
    assert_difference -> { ActiveStorage::Attachment.count }, 2 do
      post headache_logs_url, params: { headache_log: {
        start_time: Time.current, intensity: 6,
        photos: [ fixture_file_upload("photo.jpg", "image/jpeg"), fixture_file_upload("photo.heic", "image/heic") ]
      } }
    end

    assert_redirected_to headache_logs_url
    assert_equal 2, @user.headache_logs.order(:created_at).last.photos.count
  end

  test "should keep stored photos when adding more" do
    @headache_log.photos.attach(io: file_fixture("photo.jpg").open, filename: "kept.jpg")

    patch headache_log_url(@headache_log), params: { headache_log: {
      photos: [ @headache_log.photos.first.signed_id, fixture_file_upload("photo.heic", "image/heic") ]
    } }

    assert_redirected_to headache_logs_url
    assert_equal %w[ kept.jpg photo.heic ], @headache_log.photos.reload.map { |photo| photo.filename.to_s }.sort
  end

  test "should reject a sixth photo" do
    5.times { @headache_log.photos.attach(io: file_fixture("photo.jpg").open, filename: "photo.jpg") }

    patch headache_log_url(@headache_log), params: { headache_log: {
      photos: @headache_log.photos.map(&:signed_id) + [ fixture_file_upload("photo.jpg", "image/jpeg") ]
    } }

    assert_response :unprocessable_entity
    assert_select ".alert-error", /Photos can't be more than 5 per attack/
    assert_equal 5, @headache_log.photos.reload.count
  end

  test "should show the log's photos" do
    @headache_log.photos.attach(io: file_fixture("photo.jpg").open, filename: "photo.jpg")

    get headache_log_url(@headache_log)

    assert_select "img[src=?]", headache_log_photo_variant_path(@headache_log, @headache_log.photos.first, :thumb)
  end

  test "should include photos in the print report" do
    @headache_log.photos.attach(io: file_fixture("photo.jpg").open, filename: "photo.jpg")

    get headache_log_print_url

    assert_response :success
    assert_select "img[src=?]", headache_log_photo_variant_path(@headache_log, @headache_log.photos.first, :large)
  end

  test "Turbo form submissions land on the logs page instead of streaming into the form" do
    turbo_headers = { "Accept" => "text/vnd.turbo-stream.html, text/html, application/xhtml+xml" }

    patch headache_log_url(@headache_log), params: { headache_log: { intensity: 6 } }, headers: turbo_headers
    follow_redirect! headers: turbo_headers

    assert_equal "text/html", response.media_type
    assert_select "title", /Headache Logs/
  end

  test "index and form in German with a 24-hour clock" do
    @user.update!(locale: "de", time_format: "24h")
    @user.headache_logs.create!(start_time: Time.zone.parse("2026-03-14 19:05"), end_time: Time.zone.parse("2026-03-14 19:50"), intensity: 8)

    get headache_logs_url
    assert_response :success
    assert_select "html[lang=de]"
    assert_select "title", /Kopfschmerz-Tagebuch/
    assert_select "##{dom_id(@user.headache_logs.find_by!(intensity: 8))}", /Sa, 14\. Mär, 19:05/
    assert_select "##{dom_id(@user.headache_logs.find_by!(intensity: 8))}", text: /PM/, count: 0
    assert_select "body[data-hour-cycle=h23]"

    get new_headache_log_url
    assert_response :success
    assert_select "label", "Beginn"
    assert_select "legend", "Stärkster Schmerz"
    assert_select "input[type=submit][value='Attacke speichern']"
  end

  test "times honor a 12-hour preference regardless of language" do
    @user.update!(locale: "de", time_format: "12h")
    log = @user.headache_logs.create!(start_time: Time.zone.parse("2026-03-14 19:05"), intensity: 8)

    get headache_logs_url
    assert_response :success
    assert_select "##{dom_id(log)}", /Sa, 14\. Mär, 7:05 PM/
    assert_select "#forgotten_attack", /Ist diese Attacke vorbei/
    assert_select "body[data-hour-cycle=h12]"
  end

  test "English defaults to a 12-hour clock" do
    log = @user.headache_logs.create!(start_time: Time.zone.parse("2026-03-14 19:05"), end_time: Time.zone.parse("2026-03-14 19:50"), intensity: 8)

    get headache_logs_url
    assert_select "##{dom_id(log)}", /Sat, Mar 14, 7:05 PM/
  end

  test "flashes and validation errors follow the user's language" do
    @user.update!(locale: "it")

    post headache_logs_url, params: { headache_log: { start_time: "", intensity: 5 } }
    assert_response :unprocessable_entity
    assert_select ".alert-error li", /Ora di inizio/

    post headache_logs_url, params: { headache_log: { start_time: "2026-03-14T19:05", intensity: 5 } }
    assert_equal "Attacco salvato.", flash[:notice]
  end

  test "import notice pluralizes the count" do
    @user.update!(locale: "es")
    file = fixture_file_upload("test/fixtures/files/sample_logs.csv", "text/csv")

    post headache_log_import_url, params: { file: file }
    assert_includes flash[:notice], "Se importaron 3 ataques."
  end

  test "new log offers recent attack medications before preventives in the picker" do
    get new_headache_log_url

    assert_response :success
    options = css_select("button[data-action='medication-picker#add']").map { |button| button.text.squish }
    assert_equal "Zolmitriptan", options.first
    assert options.index("Oxygen") < options.index("Lithium")
    assert_select "template#dose_template_medication_#{medications(:oxygen).id} input[name=?][value=?]",
      "headache_log[medication_doses_attributes][NEW_DOSE][amount]", "15"
  end

  test "someone without medications is offered the usual abortives" do
    sign_in users(:carmine)

    get new_headache_log_url

    assert_equal %w[ Oxygen Sumatriptan Zolmitriptan ], css_select("button[data-action='medication-picker#add']").map { |button| button.text.squish }
  end

  test "creates a log with doses picked in the form, including a new medication" do
    assert_difference -> { @user.medication_doses.count }, 2 do
      post headache_logs_url, params: { headache_log: { start_time: "2026-03-01T02:00", intensity: 8, medication_doses_attributes: {
        "1" => { medication_id: medications(:oxygen).id, taken_at: "2026-03-01T02:05", amount: "15", unit: "L/min", duration_minutes: "20" },
        "2" => { medication_name: "Lidocaine nasal spray", medication_kind: "abortive", taken_at: "2026-03-01T02:10" }
      } } }
    end

    assert_redirected_to headache_logs_url
    log = @user.headache_logs.find_by!(start_time: Time.zone.parse("2026-03-01 02:00"))
    assert_equal "oxygen 15 l/min 20 min, lidocaine nasal spray", log.medication
    assert @user.medications.named("Lidocaine nasal spray").abortive?
  end

  test "can't attach another user's medication to a log" do
    assert_no_difference -> { HeadacheLog.count } do
      post headache_logs_url, params: { headache_log: { start_time: "2026-03-01T02:00", intensity: 8, medication_doses_attributes: {
        "1" => { medication_id: medications(:sumatriptan_two).id, taken_at: "2026-03-01T02:05" }
      } } }
    end

    assert_response :unprocessable_entity
  end

  test "edit shows existing doses with a rating" do
    get edit_headache_log_url(headache_logs(:three))

    assert_select "[data-medication-picker-target=doses] [data-medication-picker-target=dose]", 2
    assert_select "input[type=radio][name=?][value=helped][checked]", "headache_log[medication_doses_attributes][1][effectiveness]"
  end

  test "index asks how the medication worked after an attack ended" do
    @headache_log.update!(start_time: 2.hours.ago, end_time: 30.minutes.ago)

    get headache_logs_url

    assert_select "#dose_review_headache_log_#{@headache_log.id}" do
      assert_select "button", text: /Helped/
      assert_select "button", text: /No effect/
      assert_select "button", text: /Made it worse/
    end
  end

  test "index nudges preventives that are due" do
    get headache_logs_url

    assert_select "#due_medications", text: /Lithium/
    assert_select "#due_medications", text: /0 of 2 today/
  end

  test "the log shows its doses with amounts and ratings, its row what was taken and what helped" do
    get headache_log_url(headache_logs(:three))
    assert_select "#headache_log_#{headache_logs(:three).id} li", text: /Oxygen.*15 L\/min · 15 min\s+Helped/m

    get headache_logs_url
    assert_select "a#headache_log_#{headache_logs(:three).id}", /Oxygen/ do
      assert_select "[aria-label=Helped]"
      assert_select "[aria-label='Pain 5 out of 10']"
    end
  end

  test "the log draws how the pain went once it has been rated more than once" do
    get headache_log_url(@headache_log)
    assert_select "section svg[role=img]", count: 0

    travel_to Time.utc(2026, 12, 22, 1, 33) do
      @headache_log.update!(start_time: Time.current, end_time: Time.current + 76.minutes, pain_readings: [ PainReading.new(intensity: 8) ])
      travel 8.minutes
      @headache_log.record_pain(10)
    end
    get headache_log_url(@headache_log)

    assert_select "h1", "1:33 AM to 2:49 AM"
    assert_select "#headache_log_#{@headache_log.id}", /1 h 16 min, worst pain 10/
    assert_select "svg[role=img][aria-label=?]", "1:33 AM: 8 out of 10, 1:41 AM: 10 out of 10"
  end

  test "attacks are listed by week, latest first" do
    travel_to Time.utc(2026, 12, 24, 12, 0) do
      @user.headache_logs.destroy_all
      log_attack_for @user, "2026-12-22 01:33"
      log_attack_for @user, "2026-12-14 04:34"
      log_attack_for @user, "2026-12-20 02:54"
      log_attack_for @user, "2025-12-30 02:54"

      get headache_logs_url
    end

    assert_equal [ "This week", "December 14 to 20", "December 29 to January 4" ], css_select("#headache_logs h2").map(&:text)
    assert_equal [ "1 attack", "2 attacks", "1 attack" ], css_select("#headache_logs header p").map(&:text)
  end

  test "the top of Logs says how long since the last attack and where the cycle stands" do
    travel_to Time.utc(2026, 12, 24, 12, 0) do
      @user.headache_logs.destroy_all
      log_attack_for @user, "2026-11-29 02:49"
      log_attack_for @user, "2026-12-10 04:34"
      log_attack_for @user, "2026-12-22 01:33"

      get headache_logs_url(triggers: "nothing matches")
    end

    assert_select "#logs_summary h2", "2 days since your last attack"
    assert_select "#logs_summary", /Day 26 of this cycle, since November 29\s+This week/
    assert_equal %w[ 1 2 3 ], css_select("#logs_summary dd").map(&:text)
  end

  test "someone without attacks is shown how to start" do
    @user.headache_logs.destroy_all

    get headache_logs_url

    assert_select "#logs_summary", count: 0
    assert_select "#headache_logs h2", "No attacks yet"
    assert_select "#headache_logs a[href=?]", current_attack_path
    assert_select "#headache_logs a[href=?]", settings_path, "Import"
  end

  test "someone without attacks in the apps is sent to the website to import, where it's offered" do
    @user.headache_logs.destroy_all

    get headache_logs_url, headers: { "User-Agent" => "ClusterHeadacheTracker; platform=android; version=2.2.0; build=20200; Hotwire Native Android; bridge-components: [button]" }

    assert_select "#headache_logs a[href=?]", settings_path, count: 0
    assert_select "#headache_logs p", /Sign in at clusterheadachetracker.com in a browser/
  end

  test "an attack left open is asked about, and doesn't count as in progress" do
    @headache_log.update!(start_time: 2.days.ago, end_time: nil)

    get headache_logs_url

    assert_select "#ongoing_headache_alert", count: 0
    assert_select "#forgotten_attack form[action=?] button[name=minutes]", headache_log_ending_path(@headache_log), count: 5
    assert_select "a#headache_log_#{@headache_log.id}", /Still open/
  end

  private
    def import_csv(contents)
      Tempfile.create([ "headache_logs", ".csv" ]) do |file|
        file.write(contents)
        file.rewind

        post headache_log_import_url, params: { file: Rack::Test::UploadedFile.new(file.path, "text/csv") }
      end
    end

    def log_attack_for(user, start_time)
      user.headache_logs.create!(start_time: Time.zone.parse(start_time), end_time: Time.zone.parse(start_time) + 1.hour, intensity: 7)
    end
end
