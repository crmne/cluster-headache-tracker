import { Controller } from "@hotwired/stimulus"

// Chatwoot's own elements in our page. Its script moves them from page to page, but loses them on a visit that
// follows a redirect, so every page puts back the ones it's missing.
const CHAT_ELEMENTS = [ "cw-widget-holder", "cw-bubble-holder", "cw-widget-styles" ]
const LOADING_TIMEOUT = 10_000
const PERSON_KEY = "help-chat.person"
const CONVERSATION_KEY = "help-chat.conversation"
const CONVERSATION_DAYS = 14

const chatElements = new Map()
let loading

document.addEventListener("turbo:before-render", ({ detail: { newBody } }) => {
  for (const id of CHAT_ELEMENTS) {
    const element = document.getElementById(id) || newBody.querySelector(`#${id}`)
    if (element) chatElements.set(id, element)
  }
})

document.addEventListener("turbo:load", restoreChat)

function restoreChat() {
  for (const [ id, element ] of chatElements) {
    if (!document.getElementById(id)) document.body.append(element)
  }
}

// The help chat, loaded when someone opens it. Someone who wrote lately gets it loaded quietly, so an answer shows as
// a dot on the "?". Without the chat, the link goes where it says.
export default class extends Controller {
  static values = { url: String, token: String, integrity: String, locale: String, identifier: String, person: Object }

  connect() {
    // Once it's in the page, it learns about signing in and out right away
    if (this.wroteLately || loading) this.load().catch(() => {})
  }

  disconnect() {
    this.unread?.disconnect()
  }

  async toggle(event) {
    if (event.metaKey || event.ctrlKey || event.shiftKey) return

    event.preventDefault()
    this.element.setAttribute("aria-busy", "true")

    try {
      await this.load()
      restoreChat()
      this.remember(CONVERSATION_KEY, JSON.stringify({ person: this.identifierValue, at: Date.now() }))
      window.$chatwoot.toggle(window.$chatwoot.isOpen ? "close" : "open")
    } catch {
      Turbo.visit(this.element.href)
    } finally {
      this.element.removeAttribute("aria-busy")
    }
  }

  async load() {
    await (loading ||= this.start().catch((error) => { loading = null; throw error }))
    this.introduce()
    this.watchForAnswers()
  }

  start() {
    window.chatwootSettings = { position: "right", type: "standard", darkMode: document.body.dataset.appearance || "auto", locale: this.localeValue, showUnreadMessagesDialog: false }

    return new Promise((resolve, reject) => {
      const script = document.createElement("script")
      const giveUp = () => { script.remove(); reject(new Error("The help chat didn't load")) }
      const timeout = setTimeout(giveUp, LOADING_TIMEOUT)

      // The fingerprint in the address keeps browsers from holding on to the file from before an upgrade
      script.src = `${this.urlValue}/packs/js/sdk.js?v=${encodeURIComponent(this.integrityValue.slice(7, 23))}`
      script.integrity = this.integrityValue
      script.crossOrigin = "anonymous"
      script.onload = () => window.chatwootSDK.run({ websiteToken: this.tokenValue, baseUrl: this.urlValue })
      script.onerror = giveUp

      window.addEventListener("chatwoot:ready", () => { clearTimeout(timeout); resolve() }, { once: true })
      document.head.append(script)
    })
  }

  // Says who's writing, by their code. On a shared device, the next person never sees the last one's conversation.
  introduce() {
    const lastPerson = this.recall(PERSON_KEY) || ""
    if (lastPerson !== this.identifierValue && lastPerson) window.$chatwoot.reset()

    if (this.identifierValue) window.$chatwoot.setUser(this.identifierValue, this.personValue)
    this.remember(PERSON_KEY, this.identifierValue)
  }

  // Chatwoot marks its own bubble, which we hide, when an answer waits
  watchForAnswers() {
    const bubble = document.querySelector("#cw-bubble-holder .woot-widget-bubble")
    if (!bubble) return

    const mark = () => document.documentElement.toggleAttribute("data-help-answered", bubble.classList.contains("unread-notification") && !window.$chatwoot.isOpen)
    this.unread?.disconnect()
    this.unread = new MutationObserver(mark)
    this.unread.observe(bubble, { attributes: true, attributeFilter: [ "class" ] })
    mark()
  }

  get wroteLately() {
    try {
      const { person, at } = JSON.parse(this.recall(CONVERSATION_KEY) || "{}")
      return Boolean(person) && person === this.identifierValue && Date.now() - at < CONVERSATION_DAYS * 86_400_000
    } catch {
      return false
    }
  }

  remember(key, value) {
    try { localStorage.setItem(key, value) } catch { /* Browsers can block it */ }
  }

  recall(key) {
    try { return localStorage.getItem(key) } catch { return null }
  }
}
