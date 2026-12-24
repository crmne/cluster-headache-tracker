import { Controller } from "@hotwired/stimulus"

// Once someone changes a time, the browser asks for an end that comes after the
// start. Times saved earlier aren't questioned: someone who traveled west can
// have an attack that ended before it started by the clock on the wall.
export default class extends Controller {
  static targets = [ "start", "end" ]

  check() {
    this.endTarget.min = this.startTarget.value
  }
}
