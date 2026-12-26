require "application_system_test_case"

class RemindersTest < ApplicationSystemTestCase
  include WebPushTestHelper

  setup do
    @user = users(:one)
    @user.update!(welcome_seen_at: Time.current, last_seen_changelog: ChangelogEntry.current.key)
    sign_in @user
  end

  test "picking a time asks the browser first, then saves both" do
    with_web_push do
      visit settings_url
      browser_answers "granted"
      pick_a_time

      assert_text "Reminder saved."
      assert_equal "08:00", @user.reload.reminders.sole.time_of_day
      assert_equal "https://fcm.googleapis.com/fcm/send/test", @user.push_subscriptions.sole.endpoint
    end
  end

  test "a browser that blocks notifications gets an explanation and no reminder" do
    with_web_push do
      visit settings_url
      browser_answers "denied"
      pick_a_time

      assert_text "Your browser is blocking notifications from this site."
      assert_empty @user.reload.reminders
    end
  end

  test "a browser that already has the service worker uses it" do
    with_web_push do
      visit settings_url
      evaluate_async_script <<~JS
        const [ done ] = arguments
        navigator.serviceWorker.getRegistration()
          .then((registration) => registration || navigator.serviceWorker.register("/service-worker"))
          .then(() => navigator.serviceWorker.ready).then(() => done())
      JS
      execute_script "ServiceWorkerContainer.prototype.register = () => new Promise(() => {})"
      browser_answers "granted"
      pick_a_time

      assert_text "Reminder saved."
      assert_equal 1, @user.push_subscriptions.count
    end
  end

  test "a browser that can't receive reminders says so" do
    with_web_push do
      visit settings_url
      browser_answers "granted"
      execute_script "PushManager.prototype.subscribe = async () => { throw new DOMException('push service not available', 'AbortError') }"
      pick_a_time

      assert_text "This browser couldn't turn reminders on."
      assert_empty @user.reload.reminders
    end
  end

  test "a browser whose push service never answers says so" do
    with_web_push do
      visit settings_url
      browser_answers "granted"
      execute_script "PushManager.prototype.subscribe = () => new Promise(() => {}); document.querySelector('[data-controller=reminders]').dataset.remindersPatienceValue = 1500"
      pick_a_time

      assert_text "Turning reminders on"
      assert_text "This browser couldn't turn reminders on."
      assert_no_text "Turning reminders on"
      assert_empty @user.reload.reminders
    end
  end

  test "a browser its push service has dropped can be turned on again" do
    @user.remind "preventives", at: "08:00"

    with_web_push do
      visit settings_url
      assert_text "Your reminders don't show on this device yet."

      @user.push_subscriptions.create!(browser_params(endpoint: "https://fcm.googleapis.com/fcm/send/kept", locale: "en"))
      browser_has_subscription "https://fcm.googleapis.com/fcm/send/kept"
      assert_no_text "Your reminders don't show on this device yet."

      PushSubscription.delete_all
      browser_has_subscription "https://fcm.googleapis.com/fcm/send/kept"
      browser_answers "granted"
      click_button "Show them here"

      assert_no_text "Your reminders don't show on this device yet."
      assert_equal "https://fcm.googleapis.com/fcm/send/test", @user.reload.push_subscriptions.sole.endpoint
      assert evaluate_script("window.unsubscribed")
    end
  end

  private
    # As if it had been turned on here before, on a page opened afresh.
    def browser_has_subscription(endpoint)
      visit settings_url
      execute_script <<~JS, endpoint
        const subscription = { endpoint: arguments[0], unsubscribe: async () => window.unsubscribed = true }
        const pushManager = { getSubscription: async () => subscription, subscribe: (options) => PushManager.prototype.subscribe(options) }
        ServiceWorkerContainer.prototype.getRegistration = async () => ({ active: true, pushManager })
        PushManager.prototype.getSubscription = async () => subscription
        const section = document.querySelector("[data-controller=reminders]")
        section.replaceWith(section.cloneNode(true))
      JS
    end

    def pick_a_time
      find("#reminders summary", text: "Take your preventive").click
      within("#reminders") { click_button "8:00 AM" }
    end

    # Headless Chrome has no push service to subscribe with, so the test stands in for it.
    def browser_answers(permission)
      assert_selector "[data-controller=reminders]"
      execute_script <<~JS, permission, browser_params.stringify_keys
        const [ permission, browser ] = arguments
        Notification.requestPermission = async () => permission
        PushManager.prototype.subscribe = async () => ({
          toJSON: () => ({ endpoint: "https://fcm.googleapis.com/fcm/send/test", keys: { p256dh: browser.p256dh_key, auth: browser.auth_key } })
        })
      JS
    end
end
