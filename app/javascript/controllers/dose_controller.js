import { Controller } from "@hotwired/stimulus"

// Picking a medication fills in its usual dose, and asks for the minutes only
// when it's oxygen. A new one gets a name.
export default class extends Controller {
  static targets = [ "medication", "newName", "name", "amount", "unit", "duration" ]

  connect() {
    this.#adapt()
  }

  pick({ target }) {
    this.amountTarget.value = target.dataset.amount || ""
    this.unitTarget.value = target.dataset.unit || ""
    this.#adapt()

    if (this.#isNew) this.nameTarget.focus()
  }

  #adapt() {
    this.newNameTarget.hidden = !this.#isNew
    this.nameTarget.disabled = !this.#isNew
    this.durationTarget.hidden = this.#picked?.dataset.kind !== "oxygen"
  }

  get #isNew() {
    return this.#picked?.value === ""
  }

  get #picked() {
    return this.medicationTargets.find(input => input.checked)
  }
}
