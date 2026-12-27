class SleepLog
  # One night: from bedtime to the morning wake.
  class Night
    Wake = Struct.new(:starts_at, :ends_at, :settle) do
      def minutes = (ends_at && (ends_at - starts_at) / 60.0)
    end

    attr_reader :date, :sleeps, :wakes, :bedtime, :morning, :bedtime_settle

    def initialize(log, date)
      @log, @date = log, date
      @sleeps = log.day(date).night
      @bedtime = sleeps.first.starts_at.in_time_zone
      @morning = log.day(date + 1).morning
      before = log.sleeps[log.sleeps.index(sleeps.first) - 1] unless log.sleeps.first.equal?(sleeps.first)
      @bedtime_settle = log.settle([ before&.ends_at, bedtime - 2.hours ].compact.max, bedtime)
      @wakes = find_wakes
    end

    # False when logging began part-way through the night, so there was no bedtime to measure.
    def bedtime_known? = SleepLog.minute_of(bedtime) >= 720
    def finished? = morning.present?
    def minutes = lengths.sum
    def longest = lengths.max
    def pickups = bedtime_settle.pickups + @log.settle(bedtime, morning || sleeps.last.ends_at || @log.now).pickups

    private

    def lengths = sleeps.map { it.minutes(@log.now) }

    def find_wakes
      gaps = sleeps.each_cons(2).map { |one, two| [ one.ends_at, two.starts_at ] }
      gaps << [ sleeps.last.ends_at, nil ] if sleeps.last.ends_at && !morning
      gaps.map { |from, to| Wake.new(from.in_time_zone, to, @log.settle(from - 1, to || @log.now)) }
    end
  end
end
