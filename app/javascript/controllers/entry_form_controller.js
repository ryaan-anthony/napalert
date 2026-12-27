import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["time"]

  // Works on the clock time as written, whatever time zone the phone is in.
  nudge(event) {
    const time = new Date(`${this.timeTarget.value}Z`)
    if (isNaN(time)) return
    time.setUTCMinutes(time.getUTCMinutes() + Number(event.currentTarget.dataset.minutes))
    this.timeTarget.value = time.toISOString().slice(0, 16)
  }
}
