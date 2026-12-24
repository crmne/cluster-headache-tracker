import { Controller } from "@hotwired/stimulus"

// On pages for people who aren't signed in: whoever signed out of this browser
// shouldn't have their reminders show up on it anymore.
export default class extends Controller {
  async connect() {
    const registration = await navigator.serviceWorker?.getRegistration()
    const subscription = await registration?.pushManager?.getSubscription()

    await subscription?.unsubscribe()
  }
}
