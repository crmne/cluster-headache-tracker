import { Controller } from "@hotwired/stimulus"

// The attack screen on the home page: pick a pain level, watch the time run, end it
export default class extends Controller {
  static targets = [ "start", "attack", "done", "heading", "clock", "level", "dose", "badge", "length", "taken" ]

  disconnect() {
    clearInterval(this.ticking)
  }

  begin({ params: { level } }) {
    this.startedAt = Date.now()
    this.worst = 0
    this.doseTarget.ariaPressed = "false"
    this.feelLevel(level)
    this.show("attack")
    this.tick()
    this.ticking = setInterval(() => this.tick(), 1000)
  }

  feel({ params: { level } }) {
    this.feelLevel(level)
  }

  take() {
    this.doseTarget.ariaPressed = this.doseTarget.ariaPressed === "true" ? "false" : "true"
  }

  end() {
    clearInterval(this.ticking)
    this.badgeTargets.forEach((badge, index) => badge.hidden = index + 1 !== this.worst)
    this.lengthTarget.textContent = this.elapsed
    this.takenTarget.hidden = this.doseTarget.ariaPressed !== "true"
    this.show("done")
  }

  again() {
    this.show("start")
  }

  feelLevel(level) {
    this.worst = Math.max(this.worst, level)
    this.levelTargets.forEach((button, index) => button.ariaPressed = String(index + 1 === level))
  }

  tick() {
    this.clockTarget.textContent = this.elapsed
  }

  show(step) {
    const steps = [ this.startTarget, this.attackTarget, this.doneTarget ]
    const current = this[`${step}Target`]
    steps.forEach(element => element.hidden = element !== current)
    this.headingTargets.find(heading => current.contains(heading)).focus({ preventScroll: true })
  }

  get elapsed() {
    const seconds = Math.floor((Date.now() - this.startedAt) / 1000)
    return `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, "0")}`
  }
}
