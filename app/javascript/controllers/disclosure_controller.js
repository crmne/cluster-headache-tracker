import { Controller } from "@hotwired/stimulus"

// Opens a <details> when a link points at it, like /settings#delete_account
export default class extends Controller {
  connect() {
    if (this.element.id && window.location.hash === `#${this.element.id}`) this.element.open = true
  }
}
