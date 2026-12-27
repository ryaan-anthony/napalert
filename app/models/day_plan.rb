# The rest of today: the next nap, the ones after it and bedtime, as a 2-nap and a 3-nap day. It suggests; her cues win.
class DayPlan
  Nap = Struct.new(:starts_at, :ends_at, :live)
  # due_at is when the current wake window ends (nil while she is asleep); window is its length in minutes.
  Shape = Struct.new(:naps, :upcoming, :bedtime, :window, :due_at, :nap_number, :after_nap) do
    def bedtime_next? = nap_number >= naps
  end

  # Waiting this long for a nap that is due doesn't by itself turn a 3-nap day into a 2-nap one.
  PATIENCE = 30.minutes

  attr_reader :log, :shapes, :main, :starts_at, :earlier_naps

  # nil when there is nothing to plan: at night, on a sick day, or with too little logged.
  def self.for(log)
    return if log.last.nil? || log.today != log.now.to_date || log.night? || log.baby.sick?
    return if log.asleep? ? log.current.minutes(log.now) > 300 : log.now - log.last.occurred_at > 10.hours

    new(log)
  end

  def initialize(log)
    @log, @baby, @now = log, log.baby, log.now
    @pattern = SleepPattern.new(log)
    @naps = log.day(log.today).naps
    @morning = log.day(log.today).morning
    @starts_at = @morning || @naps.first&.starts_at || log.last.occurred_at
    @earlier_naps = guess_earlier_naps
    choose(both_shapes)
  end

  def picked? = @picked
  def naps_so_far = earlier_naps + @naps.size
  def done = @naps.select(&:ends_at)
  def long_nap_done? = done.any? { long?(it) }

  private

  def choose(options)
    suggested = options.min_by { distance(it) - (it.naps == @baby.usual_naps ? 20 : 0) }
    mine = options.find { it.naps == @baby.chosen_naps_on(log.today) }
    @picked = mine.present?
    @main = mine || suggested
    borderline = options.size > 1 && (@picked || options.all? { distance(it) <= 100 })
    @shapes = borderline ? options : [ @main ]
  end

  # Minutes between a shape's bedtime and the target.
  def distance(shape)
    waited = shape.due_at ? [ @now - shape.due_at, 0 ].max : 0
    bedtime = waited <= PATIENCE ? shape.bedtime - waited : shape.bedtime
    (bedtime - SleepLog.at(log.today, @baby.bedtime)).abs / 60.0
  end

  def both_shapes = [ 2, 3 ].filter_map { project(it, earlier_naps) }
  def long?(nap) = nap.ends_at - nap.starts_at >= SleepPattern::LONG_NAP.minutes

  # Logging began part-way through today, so naps are missing: go by which count puts bedtime nearest its target.
  def guess_earlier_naps
    return 0 if @morning || starts_at <= SleepLog.at(log.today, 630) || @naps.size > 3

    (0..(3 - @naps.size)).min_by { distance(project(3, it)) }
  end

  def project(count, earlier)
    number = earlier + @naps.size
    return if number > count && count < 3

    windows = @pattern.windows(count)
    last_nap = @naps.last
    long_done = long_nap_done?
    upcoming, window, due_at, short = [], nil, nil, false

    if last_nap && last_nap.ends_at.nil?
      length = @pattern.nap_length(count, [ number, count ].min - 1, long_done)
      upcoming << Nap.new(last_nap.starts_at, [ last_nap.starts_at + length.minutes, @now + 5.minutes ].max, true)
      long_done ||= long?(upcoming.last)
      time = upcoming.last.ends_at
    else
      time = log.last.occurred_at
      short = last_nap && last_nap.minutes(@now) < @baby.short_nap
      after_nap = last_nap.minutes(@now).round if short
    end

    (number...count).each do |index|
      length_awake = windows[index] - (short ? @baby.short_nap_cut : 0)
      starts = time + length_awake.minutes
      if upcoming.empty?
        window, due_at = length_awake, starts
        starts = [ starts, @now ].max
      end
      length = @pattern.nap_length(count, index, long_done)
      long_done ||= length >= SleepPattern::LONG_NAP
      upcoming << Nap.new(starts, time = starts + length.minutes, false)
      short = false
    end

    length_awake = (windows[[ count, number ].max] || windows.last) - (short ? @baby.short_nap_cut : 0)
    bedtime = time + length_awake.minutes
    if upcoming.empty?
      window, due_at = length_awake, bedtime
      bedtime = [ bedtime, @now ].max
    end
    Shape.new([ count, number ].max, upcoming, bedtime.in_time_zone, window, due_at&.in_time_zone, number, after_nap)
  end
end
