import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { since: Number, seconds: Boolean }

  connect() {
    this.draw()
    this.timer = setInterval(() => this.draw(), 1000)
  }

  disconnect() { clearInterval(this.timer) }
  sinceValueChanged() { this.draw() }

  draw() {
    const seconds = Math.max(0, Math.floor((Date.now() - this.sinceValue) / 1000)), pad = (n) => String(n).padStart(2, "0")
    const minutes = Math.round(seconds / 60)
    const text = this.secondsValue ? `${Math.floor(seconds / 60)}:${pad(seconds % 60)}` : minutes < 60 ? `${minutes}m` : `${Math.floor(minutes / 60)}h ${pad(minutes % 60)}m`
    if (this.element.textContent !== text) this.element.textContent = text
  }
}
