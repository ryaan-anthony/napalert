import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

const STORE = "waiting-taps"
const HOLD = 480

// The big buttons. A tap is kept on the phone until the server has it, so one made with no signal isn't lost.
export default class extends Controller {
  static targets = ["pad", "feed", "ounces"]
  static values = { url: String, sheetUrl: String }

  connect() {
    this.retry = setInterval(() => this.flush(), 15000)
    this.flush()
  }

  disconnect() {
    clearInterval(this.retry)
    clearTimeout(this.timer)
  }

  // ── Tap or hold ──
  press(event) {
    const button = event.target.closest("[data-kind]")
    this.held = false
    if (!button) return
    this.start = [event.clientX, event.clientY]
    this.padTarget.dataset.busy = ""
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.hold(button), HOLD)
  }

  move(event) {
    if (this.start && Math.hypot(event.clientX - this.start[0], event.clientY - this.start[1]) > 12) clearTimeout(this.timer)
  }

  release() {
    clearTimeout(this.timer)
    if (this.ouncesTarget.hidden) delete this.padTarget.dataset.busy
  }

  // Right click, or a phone's own long press.
  menu(event) {
    event.preventDefault()
    const button = event.target.closest("[data-kind]")
    if (button && !this.held) this.hold(button)
  }

  hold(button) {
    clearTimeout(this.timer)
    this.held = true
    navigator.vibrate?.(25)
    this.openSheet(`${this.sheetUrlValue}?kind=${button.dataset.kind}`)
  }

  tap(event) {
    if (this.held) return void (this.held = false)
    const { kind, ounces } = event.target.closest("[data-kind], [data-ounces]")?.dataset || {}
    if (ounces !== undefined) {
      this.pickOunces(false)
      if (Number(ounces)) this.log({ kind: "formula", ounces: Number(ounces) })
    } else if (kind === "formula") this.pickOunces(true)
    else if (kind) this.log({ kind })
  }

  pickOunces(open) {
    this.ouncesTarget.hidden = !open
    this.feedTargets.forEach((button) => (button.hidden = open))
    if (open) this.padTarget.dataset.busy = ""
    else delete this.padTarget.dataset.busy
  }

  // From the "log it earlier" sheet.
  earlier(event) {
    this.last = null
    this.log(event.detail)
  }

  // ── Sending ──
  log(tap) {
    const now = Date.now()
    if (this.last?.kind === tap.kind && now - this.last.at < 1200) return // a double tap
    this.last = { kind: tap.kind, at: now }
    navigator.vibrate?.(25)
    this.save([...this.waiting(), { at: now, client_id: this.id(), ...tap }])
    this.flush(true)
  }

  async flush(tapped = false) {
    if (this.sending) return void (this.again = tapped === true)
    this.sending = true
    let done = false
    try {
      for (let queue = this.waiting(); queue.length; queue = this.waiting()) {
        const result = await this.send(queue[0])
        if (!result) {
          if (tapped === true) this.toast({ text: "No connection. Saved on this phone" })
          break
        }
        this.save(this.waiting().filter((tap) => tap.client_id !== queue[0].client_id))
        done = true
        if (result.toast) this.toast(result.toast)
        if (result.sheet) this.openSheet(result.sheet)
      }
    } finally {
      this.sending = false
      this.announce()
    }
    if (done) Turbo.session.refresh(location.href)
    if (this.again) { this.again = false; this.flush(true) }
  }

  // The server's answer, or null to try again later.
  async send(tap) {
    try {
      const response = await fetch(this.urlValue, {
        method: "POST", signal: AbortSignal.timeout(10000), body: JSON.stringify({ tap }),
        headers: { "Content-Type": "application/json", Accept: "application/json", "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content }
      })
      if (response.status === 401) return void Turbo.visit(location.href)
      if (response.status === 400) return { toast: { text: "That couldn't be logged" } }
      if (!response.headers.get("Content-Type")?.includes("json")) return null
      return await response.json()
    } catch {
      return null
    }
  }

  waiting() {
    try { return JSON.parse(localStorage.getItem(STORE)) || [] } catch { return this.memory || [] }
  }

  save(taps) {
    this.memory = taps
    try { localStorage.setItem(STORE, JSON.stringify(taps)) } catch { /* private browsing: kept in memory */ }
  }

  announce() { window.dispatchEvent(new CustomEvent("tap:waiting", { detail: this.waiting().length })) }
  toast(detail) { window.dispatchEvent(new CustomEvent("toast:show", { detail })) }
  openSheet(url) { window.dispatchEvent(new CustomEvent("sheet:open", { detail: url })) }
  id() { return crypto.randomUUID?.() || Date.now().toString(36) + Math.random().toString(36).slice(2) }
}
