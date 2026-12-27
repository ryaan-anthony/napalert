import { Controller } from "@hotwired/stimulus"

// "Log it earlier": hands the tap, with its time, to the keys.
export default class extends Controller {
  static values = { kind: String }

  ago(event) { this.log({ at: Date.now() - event.currentTarget.dataset.minutes * 60000 }) }

  save(event) {
    event.preventDefault()
    this.log({ local_time: new FormData(this.element).get("entry[local_time]") })
  }

  log(time) {
    const ounces = Number(new FormData(this.element).get("entry[ounces]")) || undefined
    this.element.closest("dialog").close()
    window.dispatchEvent(new CustomEvent("tap:log", { detail: { kind: this.kindValue, ounces, ...time } }))
  }
}
