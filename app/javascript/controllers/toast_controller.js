import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

export default class extends Controller {
  static values = { undoUrl: String, restoreUrl: String }

  show({ detail: { text, undo, restore, edit } }) {
    this.element.replaceChildren(Object.assign(document.createElement("span"), { textContent: text }))
    if (undo) this.button("Undo", () => this.post(this.undoUrlValue, undo))
    if (restore) this.button("Undo", () => this.post(this.restoreUrlValue, restore))
    if (edit) this.button("Edit", () => window.dispatchEvent(new CustomEvent("sheet:open", { detail: `/entries/${edit}/edit` })))
    this.element.hidden = false
    clearTimeout(this.timer)
    this.timer = setTimeout(() => (this.element.hidden = true), 7000)
  }

  button(label, action) {
    const button = Object.assign(document.createElement("button"), { textContent: label, type: "button" })
    button.addEventListener("click", () => { this.element.hidden = true; action() })
    this.element.append(button)
  }

  async post(url, ids) {
    const headers = { "Content-Type": "application/json", Accept: "application/json", "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content }
    const response = await fetch(url, { method: "POST", headers, body: JSON.stringify({ ids }) }).catch(() => null)
    response?.ok ? Turbo.session.refresh(location.href) : this.show({ detail: { text: "That didn't undo. Check your connection" } })
  }
}
