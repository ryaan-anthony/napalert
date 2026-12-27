# Saves one tap, unless it contradicts what is already logged.
class Tap
  include TimeText

  SAME = 3.minutes # both parents tapping "Woke up" for one waking

  attr_reader :baby, :user, :kind, :at, :client_id, :ounces, :entry, :status, :text

  def initialize(baby:, user:, kind:, at:, client_id:, ounces: nil)
    @baby, @user, @kind, @client_id, @ounces = baby, user, kind, client_id, ounces
    @at = [ at, Time.current ].min # a phone's clock can run a little fast
  end

  %i[saved invalid].each { |name| define_method(:"#{name}?") { status == name } }

  # Locked, so two phones tapping at once are taken one after the other.
  def save
    baby.with_lock { decide }
    self
  end

  private

  def decide
    if (@entry = baby.entries.find_by(client_id:))
      return finish(:repeated, "#{entry.label}, #{clock(entry.occurred_at)}")
    end

    log = SleepLog.recent(baby, now: [ at, Time.current ].max)
    return if clashes_with_sleep?(log) || clashes_with_shush?(log)

    @entry = baby.entries.new(user:, kind:, occurred_at: at, client_id:, ounces:)
    if entry.save
      finish(:saved, [ entry.label, entry.ounces_text ].compact.join(" ") + ", #{clock(at)}")
    else
      finish(:invalid, "That couldn't be logged")
    end
  end

  def clashes_with_sleep?(log)
    return unless kind.in?(%w[asleep awake])

    before = log.state_at(at)
    return unless before&.kind == kind

    at - before.occurred_at < SAME ? finish(:already, "Already logged at #{clock(before.occurred_at)}") : finish(:missed)
  end

  def clashes_with_shush?(log)
    return unless kind == "shush_start" && log.live_shush && log.live_shush.occurred_at <= at

    finish(:already, "Already going since #{clock(log.live_shush.occurred_at)}")
  end

  def finish(status, text = nil)
    @status, @text = status, text
    true
  end
end
