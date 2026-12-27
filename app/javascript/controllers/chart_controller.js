import { Controller } from "@hotwired/stimulus"

const DAY = 864e5
const NS = "http://www.w3.org/2000/svg"

// Nightly dots with their 7-night average as a line. Drawn at the element's own width, so labels keep their size.
export default class extends Controller {
  static values = { series: Array, unit: String, height: Number, step: Number }

  connect() {
    this.resizes = new ResizeObserver(() => this.draw())
    this.resizes.observe(this.element)
  }

  disconnect() { this.resizes.disconnect() }

  draw() {
    const width = this.element.clientWidth, height = this.heightValue
    if (!width) return
    if (this.seriesValue.length < 2) return void (this.element.innerHTML = `<p class="soft small">Needs two nights.</p>`)

    const points = this.seriesValue.map(([date, value]) => ({ day: Date.parse(date), value }))
    const minutes = this.unitValue === "minutes"
    const left = minutes ? 46 : 22, right = width - 10, top = 14, bottom = height - 26
    const max = Math.max(this.stepValue * 2, Math.ceil(Math.max(...points.map((p) => p.value)) / this.stepValue) * this.stepValue)
    const [first, last] = [points[0].day, points.at(-1).day]
    const x = (p) => left + ((p.day - first) / (last - first)) * (right - left), y = (value) => bottom - (value / max) * (bottom - top)
    const average = points.map((p) => {
      const week = points.filter((q) => q.day <= p.day && p.day - q.day < 6.5 * DAY)
      return { day: p.day, value: week.reduce((sum, q) => sum + q.value, 0) / week.length }
    })

    const svg = this.shape("svg", { height, viewBox: `0 0 ${width} ${height}`, role: "img", "aria-label": `${points.length} nights. Latest 7-night average ${this.text(average.at(-1).value, true)}` })
    for (const value of [0, max / 2, max].filter((v) => minutes || Number.isInteger(v))) {
      svg.append(this.shape("line", { class: "grid", x1: left, x2: right, y1: y(value), y2: y(value) }))
      svg.append(this.label(left - 6, y(value) + 4, "end", minutes && value >= 60 ? `${Math.round(value / 6) / 10}h` : minutes ? `${value}m` : value))
    }
    points.forEach((p) => svg.append(this.shape("circle", { class: "dot", cx: x(p), cy: y(p.value), r: 3.5 })))
    svg.append(this.shape("polyline", { class: "avg", points: average.map((p) => `${x(p)},${y(p.value)}`).join(" ") }))
    svg.append(this.shape("circle", { class: "end", cx: x(average.at(-1)), cy: y(average.at(-1).value), r: 5 }))
    svg.append(this.label(left, height - 6, "start", this.date(first)), this.label(right, height - 6, "end", this.date(last)))
    const hair = this.shape("line", { class: "hair", y1: top, y2: bottom, visibility: "hidden" })
    svg.append(hair)
    const tip = Object.assign(document.createElement("div"), { className: "tip", hidden: true })
    this.element.replaceChildren(svg, tip)

    this.element.onpointermove = this.element.onpointerdown = (event) => {
      const at = event.clientX - this.element.getBoundingClientRect().left
      const i = points.reduce((best, p, j) => (Math.abs(x(p) - at) < Math.abs(x(points[best]) - at) ? j : best), 0)
      hair.setAttribute("x1", x(points[i]))
      hair.setAttribute("x2", x(points[i]))
      hair.setAttribute("visibility", "visible")
      tip.hidden = false
      tip.textContent = `${this.date(points[i].day)}: ${this.text(points[i].value)} (avg ${this.text(average[i].value, true)})`
      tip.style.left = `${Math.min(width - tip.offsetWidth, Math.max(0, x(points[i]) - tip.offsetWidth / 2))}px`
    }
    this.element.onpointerleave = () => { tip.hidden = true; hair.setAttribute("visibility", "hidden") }
  }

  text(value, average = false) {
    if (this.unitValue !== "minutes") return average ? value.toFixed(1) : String(value)
    const minutes = Math.round(value)
    return minutes < 60 ? `${minutes}m` : `${Math.floor(minutes / 60)}h ${String(minutes % 60).padStart(2, "0")}m`
  }

  date(day) { return new Date(day).toLocaleDateString("en-US", { month: "short", day: "numeric", timeZone: "UTC" }) }
  label(x, y, anchor, text) { return Object.assign(this.shape("text", { x, y, "text-anchor": anchor }), { textContent: text }) }

  shape(name, attributes) {
    const element = document.createElementNS(NS, name)
    for (const key in attributes) element.setAttribute(key, attributes[key])
    return element
  }
}
