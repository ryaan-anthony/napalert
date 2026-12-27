import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  get frame() { return this.element.querySelector("turbo-frame") }

  load(event) { this.frame.src = event.detail }
  open() { if (this.frame.childElementCount && !this.element.open) this.element.showModal() }
  submitted(event) { if (event.detail.success) this.element.close() }
  backdrop(event) { if (event.target === this.element || event.target.closest("[data-close]")) this.element.close() }

  clear() {
    this.frame.removeAttribute("src")
    this.frame.replaceChildren()
  }
}
