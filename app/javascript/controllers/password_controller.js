import { Controller } from "@hotwired/stimulus"

// Shows a new password, to catch a typo before it locks anyone out
export default class extends Controller {
  static targets = ["field"]

  toggle({ target }) {
    this.fieldTarget.type = target.checked ? "text" : "password"
  }
}
