# What the Now page says at the top: how long she has been awake or asleep, and what comes next.
class NowStatus
  include TimeText

  attr_reader :log, :plan, :caption, :since, :headline, :slot, :arc_from, :arc_to, :right_label

  def initialize(log)
    @log = log
    @plan = DayPlan.for(log)
    @sick = log.baby.sick?
    @night = log.night(log.today) if log.night?
    if log.last.nil? then nothing_yet
    elsif log.asleep? then asleep
    elsif log.up_at_night? then up_at_night
    else awake
    end
  end

  def sick? = @sick
  def night = @night
  def moon? = log.asleep? || log.up_at_night?
  def shush = log.live_shush
  def elapsed = since && duration((log.now - since) / 60)

  # This settle: since she last woke or went down.
  def settle = @settle ||= log.settle(settle_from, log.now + 1)
  def putdowns = log.entries.count { it.putdown? && it.occurred_at > settle_from }
  def last_feed(kind) = log.entries.reverse_each.find { it.kind == kind && it.occurred_at > 1.day.ago }

  private

  def settle_from = log.last ? log.last.occurred_at - 1 : log.now - 1.day
  def about(time) = clock(nearest_five(time))

  def nothing_yet
    @caption, @headline = "Nothing logged yet", "Tap what she's doing now"
  end

  def asleep
    sleep = log.current
    @since = @arc_from = sleep.starts_at
    @slot = :place
    if sleep.night
      @caption = "Asleep"
      @headline = @night.wakes.empty? ? "No wakes so far" : "#{count(@night.wakes.size, "wake")} so far"
      @arc_from, @arc_to = @night.bedtime, @night.bedtime + 11.hours
      @slot = :too_long if sleep.minutes(log.now) > 14 * 60
    else
      number = plan ? plan.main.nap_number : log.day(sleep.date).naps.size
      @caption = "Asleep, nap #{number}#{" of #{plan.main.naps}" if plan}"
      @slot = :too_long if sleep.minutes(log.now) > 4 * 60
      return unless plan

      @arc_to = plan.main.upcoming.first.ends_at
      @right_label = about(@arc_to)
      @headline = "Up around #{@right_label}"
    end
  end

  def up_at_night
    wake = @night.wakes.last
    @since = wake.starts_at
    @caption = "Night wake #{@night.wakes.size}"
    @headline = "Down at #{clock(@night.bedtime)}"
    @arc_from, @arc_to = @night.bedtime, @night.bedtime + 11.hours
    @slot = wake.settle.feeds.any? ? "Fed #{clock(wake.settle.feeds.last.occurred_at)}" : "Longest stretch #{duration(@night.longest)}"
  end

  def awake
    @since = @arc_from = log.last.occurred_at
    @caption = "Awake"
    return @headline = "Sleep is sleep right now" if sick?
    return unless plan

    shape = plan.main
    @arc_to = shape.due_at
    @right_label = about(shape.due_at)
    @headline = coming_up(shape, (shape.due_at - log.now) / 60)
    @slot = shape.after_nap ? "Shorter window after a #{shape.after_nap} min nap" : "#{duration(shape.window)} window"
  end

  def coming_up(shape, minutes_left)
    what = shape.bedtime_next? ? "Bedtime" : "Nap"
    if minutes_left > 10 then "#{shape.bedtime_next? ? "Bedtime" : "Next nap"} about #{about(shape.due_at)}"
    elsif minutes_left.positive? then "#{what} window opening soon"
    else "#{what} time, whenever she's ready"
    end
  end

  def count(number, noun) = ActionController::Base.helpers.pluralize(number, noun)
end
