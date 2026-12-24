import { Controller } from "@hotwired/stimulus"

// Asks the browser to show reminders before a time for one is saved, and tells
// the server where to send them. iPhones only offer this to a website that was
// added to the Home Screen.
export default class extends Controller {
  static targets = [ "unsupported", "blocked", "failed", "elsewhere", "choices" ]
  static values = { key: String, url: String, active: Boolean }

  async connect() {
    if (this.#supported) {
      this.elsewhereTarget.hidden = !this.activeValue || Boolean(await this.#subscription())
    } else {
      this.unsupportedTarget.hidden = false
      this.choicesTarget.hidden = !this.activeValue
    }
  }

  async allow(event) {
    const form = event.target

    if (this.#supported && !form.dataset.allowed) {
      event.preventDefault()
      event.stopImmediatePropagation()

      if (await this.#subscribe()) {
        form.dataset.allowed = true
        form.requestSubmit()
      }
    }
  }

  async allowHere() {
    this.elsewhereTarget.hidden = await this.#subscribe()
  }

  async #subscribe() {
    const allowed = await Notification.requestPermission() === "granted"
    this.blockedTarget.hidden = allowed

    return allowed && this.#connectBrowser()
  }

  // Some browsers have notifications but no push service, or have it turned off.
  async #connectBrowser() {
    const connected = await this.#save().catch(() => false)
    this.failedTarget.hidden = connected

    return connected
  }

  async #save() {
    const subscription = await this.#subscription() || await this.#newSubscription()
    const { endpoint, keys } = subscription.toJSON()
    const response = await fetch(this.urlValue, {
      method: "POST",
      headers: { "Content-Type": "application/json", "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content },
      body: JSON.stringify({ push_subscription: { endpoint, p256dh_key: keys.p256dh, auth_key: keys.auth } })
    })

    return response.ok
  }

  async #newSubscription() {
    await navigator.serviceWorker.register("/service-worker")
    const registration = await navigator.serviceWorker.ready

    return registration.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: this.keyValue })
  }

  async #subscription() {
    const registration = await navigator.serviceWorker.getRegistration()

    return registration?.pushManager.getSubscription()
  }

  get #supported() {
    return "serviceWorker" in navigator && "PushManager" in window && "Notification" in window
  }
}
