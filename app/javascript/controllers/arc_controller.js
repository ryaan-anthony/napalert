import { Controller } from "@hotwired/stimulus"

// Moves the sun or moon along the arc from one time to another.
export default class extends Controller {
  static targets = ["done", "orb"]
  static values = { from: Number, to: Number }

  connect() {
    this.draw()
    this.timer = setInterval(() => this.draw(), 10000)
  }

  disconnect() { clearInterval(this.timer) }

  draw() {
    if (!this.fromValue) return
    const part = this.toValue ? Math.min(1, Math.max(0, (Date.now() - this.fromValue) / (this.toValue - this.fromValue))) : 0.5
    const [x, y] = this.point(part)
    this.orbTarget.setAttribute("transform", `translate(${x.toFixed(1)} ${y.toFixed(1)})`)
    this.doneTarget.setAttribute("stroke-dasharray", `${((this.length(part) / this.length(1)) * 100).toFixed(1)} 200`)
  }

  // The same curve as the path: M26 150 Q180 -98 334 150.
  point(t) {
    const mix = (a, b, c) => a * (1 - t) ** 2 + 2 * b * t * (1 - t) + c * t * t
    return [mix(26, 180, 334), mix(150, -98, 150)]
  }

  length(part) {
    let total = 0, last = this.point(0)
    for (let i = 1; i <= 24; i++) {
      const next = this.point((part * i) / 24)
      total += Math.hypot(next[0] - last[0], next[1] - last[1])
      last = next
    }
    return total
  }
}
