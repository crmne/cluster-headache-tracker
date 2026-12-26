import { Controller } from "@hotwired/stimulus"

// Asks the browser to show reminders before a time for one is saved, and tells
// the server where to send them. iPhones only offer this to a website that was
// added to the Home Screen.
export default class extends Controller {
  static targets = [ "unsupported", "blocked", "connecting", "failed", "elsewhere", "choices" ]
  static values = { key: String, url: String, active: Boolean, known: Array, patience: { type: Number, default: 60_000 } }

  async connect() {
    if (this.#supported) {
      this.elsewhereTarget.hidden = !this.activeValue || Boolean(await this.#knownSubscription())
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

  // Some browsers have notifications but no push service, or have it turned off:
  // they refuse, or never answer. Chrome can take half a minute the first time,
  // since Google turns new installs away at first and it waits before trying again.
  async #connectBrowser() {
    this.failedTarget.hidden = true
    this.connectingTarget.hidden = false

    const connected = await Promise.race([ this.#save(), this.#runOutOfPatience() ]).catch(() => false)
    this.connectingTarget.hidden = true
    this.failedTarget.hidden = connected

    return connected
  }

  #runOutOfPatience() {
    return new Promise(resolve => setTimeout(resolve, this.patienceValue, false))
  }

  async #save() {
    const subscription = await this.#knownSubscription() || await this.#newSubscription()
    const { endpoint, keys } = subscription.toJSON()
    const response = await fetch(this.urlValue, {
      method: "POST",
      headers: { "Content-Type": "application/json", "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content },
      body: JSON.stringify({ push_subscription: { endpoint, p256dh_key: keys.p256dh, auth_key: keys.auth } })
    })

    return response.ok
  }

  // One the server doesn't know is one its push service has dropped, so it's replaced.
  async #newSubscription() {
    const { pushManager } = await this.#registration()
    await (await pushManager.getSubscription())?.unsubscribe()

    return pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: this.keyValue })
  }

  // Registering a service worker the browser already has can leave Chrome without an answer.
  async #registration() {
    const registration = await navigator.serviceWorker.getRegistration()
    if (registration?.active) return registration

    await navigator.serviceWorker.register("/service-worker")
    return navigator.serviceWorker.ready
  }

  async #knownSubscription() {
    const registration = await navigator.serviceWorker.getRegistration()
    const subscription = await registration?.pushManager.getSubscription()

    return subscription && this.knownValue.includes(await this.#digest(subscription.endpoint)) ? subscription : null
  }

  // The same as PushSubscription.digest
  async #digest(endpoint) {
    const bytes = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(endpoint))

    return Array.from(new Uint8Array(bytes), byte => byte.toString(16).padStart(2, "0")).join("")
  }

  get #supported() {
    return "serviceWorker" in navigator && "PushManager" in window && "Notification" in window
  }
}
