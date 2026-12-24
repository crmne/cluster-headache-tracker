import { Controller } from "@hotwired/stimulus"
import { t } from "i18n"

// Puts the picked pain level into words
export default class extends Controller {
  static targets = [ "level", "description" ]

  connect() {
    this.describe()
  }

  describe() {
    const level = this.levelTargets.find(input => input.checked)?.value

    this.descriptionTarget.textContent = level ? t(`intensity.level_${level}`) : ""
  }
}
