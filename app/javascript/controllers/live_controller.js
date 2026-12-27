import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// Keeps an open page current: asks every few seconds whether anything was logged, and refreshes in place if so. Also
// refreshes each minute, since "Next nap about 3:40" changes on its own.
export default class extends Controller {
  static targets = ["status"]
  static values = { url: String, version: String }

  connect() {
    this.refreshedAt = Date.now()
    this.timer = setInterval(() => this.check(), 4000)
    this.wake = () => { if (!document.hidden) this.check(true) }
    this.waiting = (event) => { this.pending = event.detail; this.show() }
    document.addEventListener("visibilitychange", this.wake)
    window.addEventListener("tap:waiting", this.waiting)
  }

  disconnect() {
    clearInterval(this.timer)
    document.removeEventListener("visibilitychange", this.wake)
    window.removeEventListener("tap:waiting", this.waiting)
  }

  async check(now = false) {
    if (document.hidden || this.checking) return
    this.checking = true
    try {
      const response = await fetch(this.urlValue, { cache: "no-store", headers: { "X-Requested-With": "XMLHttpRequest" }, signal: AbortSignal.timeout(8000) })
      if (response.redirected) return Turbo.visit(location.href)
      this.offline = !response.ok
      const version = response.ok ? await response.text() : this.versionValue
      if (version !== this.versionValue || now || Date.now() - this.refreshedAt > 60000) this.refresh()
    } catch {
      this.offline = true
    } finally {
      this.checking = false
      this.show()
    }
  }

  // Never under someone's thumb: not with a sheet open, a button held or a field being typed in.
  refresh() {
    if (this.offline || document.querySelector("dialog[open], [data-busy], input:focus")) return
    this.refreshedAt = Date.now()
    Turbo.session.refresh(location.href)
  }

  show() {
    this.statusTarget.textContent = this.pending ? `${this.pending} waiting to sync` : this.offline ? "Offline" : "Synced"
  }
}
