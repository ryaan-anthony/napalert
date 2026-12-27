import { Controller } from "@hotwired/stimulus"

// Hands a message from the server to the toast, once.
export default class extends Controller {
  static values = { message: Object }

  connect() {
    window.dispatchEvent(new CustomEvent("toast:show", { detail: this.messageValue }))
    this.element.remove()
  }
}
