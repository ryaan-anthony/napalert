# Writes a log the way it reads: log("7:00" => "awake", "9:00" => "asleep"). Times after midnight are "+1 2:10".
module LogHelpers
  DAY = Date.new(2026, 12, 10)

  def at(text, day: DAY)
    days, clock = text.match?(/\A[+-]\d/) ? text.split : [ "0", text ]
    hour, minute = clock.split(":").map(&:to_i)
    SleepLog.at(day + days.to_i, hour * 60 + minute)
  end

  def log(entries = nil, day: DAY, baby: Baby.current, **more)
    (entries || more).flat_map do |time, kinds|
      Array(kinds).map { |kind| create(:entry, baby:, user: nil, kind:, occurred_at: at(time, day:)) }
    end
  end

  # An ordinary day and night: three naps, bedtime at 7, one wake.
  def log_ordinary_day(day, pickups: 0, first_window: 120)
    first = 420 + first_window
    clock = ->(minute) { format("%d:%02d", *minute.divmod(60)) }
    log({ "7:00" => "awake", clock[first] => "asleep", clock[first + 60] => "awake", "12:15" => "asleep", "13:45" => "awake", "16:15" => "asleep", "17:00" => "awake",
          "18:45" => "shush_start", "18:50" => Array.new(pickups, "pickup"), "18:55" => "shush_stop", "19:30" => "asleep", "+1 1:00" => "awake",
          "+1 1:20" => "asleep" }, day:)
  end

  def read(now) = SleepLog.recent(Baby.current, now: at(now))
end

RSpec.configure do |config|
  config.include LogHelpers
  config.include ActiveSupport::Testing::TimeHelpers
  config.include ActiveJob::TestHelper
  config.after { travel_back }
end
