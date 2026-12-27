module ApplicationHelper
  include TimeText

  FLAGS = {
    missed_wake: "Missed wake-up?", missed_sleep: "Missed a sleep?", check_time: "Check time",
    never_stopped: "Never stopped", too_long: "Over 2 hours"
  }.freeze

  def flag_text(flag) = FLAGS.fetch(flag)
  def pickups_text(number) = pluralize(number, "pick-up")
  def feeds_text(feeds) = feeds.map { it.nurse? ? "nursed" : [ "formula", it.ounces_text ].compact.join(" ") }.join(", ")
  def shush_text(minutes) = ("shush-pat #{duration(minutes)}" if minutes >= 0.5)

  def settle_text(settle)
    [ shush_text(settle.minutes), (pickups_text(settle.pickups) if settle.pickups.positive?), feeds_text(settle.feeds).presence ].compact.join(", ")
  end

  def ago(time)
    minutes = (Time.current - time) / 60
    minutes < 1 ? "just now" : "#{duration(minutes)} ago"
  end

  def entry_details(entry, log)
    sleep = log.sleeps.find { it.entry == entry } if entry.asleep?
    kind = [ (duration(sleep.minutes(log.now)) if sleep.ends_at), sleep.night ? "night sleep" : "nap" ].compact.join(" ") if sleep
    [ kind, Entry::PLACES[entry.place]&.downcase, entry.ounces_text ].compact.join(", ")
  end

  # Where a moment falls on a timeline, as a CSS percentage.
  def percent(time, from, to) = "#{((time - from) / (to - from) * 100).clamp(0, 100).round(2)}%"

  def span_style(starts, ends, from, to)
    left = ((starts - from) / (to - from) * 100).clamp(0, 100)
    right = ((ends - from) / (to - from) * 100).clamp(0, 100)
    "left:#{left.round(2)}%;width:#{(right - left).round(2)}%"
  end

  # A row of choices that works without any script: radio buttons drawn as chips.
  def chips(form, field, options, value)
    tag.div(class: "row", role: "radiogroup") do
      safe_join(options.map do |key, text|
        tag.label(class: "chip") { form.radio_button(field, key, checked: value.to_s == key.to_s) + text }
      end)
    end
  end

  def minute_text(minute) = Time.zone.local(2000, 1, 1, minute / 60, minute % 60).strftime("%-l:%M %p")
end
