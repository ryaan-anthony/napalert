# Turns taps into sleeps, days and nights. Nothing here is stored: it is worked out from the entries each time, so an
# edited or backdated entry corrects everything that follows from it.
#
# A day runs from morning wake to morning wake, so a 2 AM wake belongs to the evening before.
class SleepLog
  Sleep = Struct.new(:entry, :ends_at, :night, :date) do
    def starts_at = entry.occurred_at
    def minutes(now) = ((ends_at || now) - starts_at) / 60.0
  end
  Span = Struct.new(:starts_at, :ends_at, :entry)
  Day = Struct.new(:date, :naps, :night, :morning)
  Settle = Struct.new(:minutes, :pickups, :feeds)

  RESETTLE = 45.minutes  # back asleep this soon after a night wake is still the same night
  LONGEST_SETTLE = 2.hours

  attr_reader :baby, :now, :entries, :sleeps, :flags, :days, :current, :last, :live_shush, :today

  def self.recent(baby, now: Time.current, days: 17)
    new(baby, baby.entries.kept.where(occurred_at: (now - days.days)..).in_order.includes(:user).to_a, now:)
  end

  def initialize(baby, entries, now: Time.current)
    @baby = baby
    @now = now.in_time_zone
    @entries = entries
    @times = entries.map(&:occurred_at)
    @sleeps, @spans, @lone_wakes, @flags = [], [], [], {}
    @days = {}
    read_entries
    find_mornings
    find_today
  end

  def asleep? = current.present?
  def any? = last.present?
  def night? = current ? current.night : up_at_night?
  def up_at_night? = @night_wake.present?
  def day(date) = days[date] || Day.new(date, [], [], nil)
  def day_sleep(date) = day(date).naps.sum { it.minutes(now) }

  # The last fell asleep or woke up at a moment, ignoring any that contradict the one before.
  def state_at(time)
    entries.reverse_each.find { it.sleep? && it.occurred_at <= time && !%i[missed_wake missed_sleep].include?(flags[it.id]) }
  end

  def date_for(time)
    time = time.in_time_zone
    morning = day(time.to_date).morning
    early = morning ? time < morning : self.class.minute_of(time) < baby.morning_from
    early ? time.to_date - 1 : time.to_date
  end

  def entries_on(date) = entries_between(at(date, 0), at(date + 2, 0)).select { date_for(it.occurred_at) == date }

  # Settling after `from`, up to and including `to`.
  def settle(from, to)
    minutes = spans.sum { [ [ it.ends_at, to ].min - [ it.starts_at, from ].max, 0 ].max } / 60.0
    minutes += [ [ to, now ].min - [ live_shush.occurred_at, from ].max, 0 ].max / 60.0 if live_shush
    found = entries_between(from, to).select { it.occurred_at > from }
    Settle.new(minutes, found.count(&:pickup?), found.select(&:feed?))
  end

  def night(date)
    @nights ||= {}
    @nights.fetch(date) { @nights[date] = (Night.new(self, date) if day(date).night.any?) }
  end

  def nights = days.keys.sort.filter_map { night(it) }
  def spans_between(from, to) = spans.select { it.ends_at > from && it.starts_at < to }

  def at(date, minute) = self.class.at(date, minute)
  def self.at(date, minute) = Time.zone.local(date.year, date.month, date.day, minute / 60, minute % 60)
  def self.minute_of(time) = time.in_time_zone.then { it.hour * 60 + it.min }

  private

  attr_reader :spans

  def entries_between(from, to)
    first = @times.bsearch_index { it >= from } or return []
    entries[first...(@times.bsearch_index { it > to } || entries.size)]
  end

  def read_entries
    shush = previous = nil
    entries.each_with_index do |entry, index|
      if entry.asleep?
        next flags[entry.id] = :missed_wake if current

        shush = close(shush, entry.occurred_at)
        start_sleep(entry, previous, index)
      elsif entry.awake?
        next flags[entry.id] = :missed_sleep if current.nil? && last&.awake?

        if current
          current.ends_at = entry.occurred_at
          previous, @current = current, nil
        else
          @lone_wakes << entry.occurred_at.in_time_zone
        end
        @last = entry
      elsif entry.shush_start?
        shush ||= entry
      elsif entry.shush_stop?
        shush = close(shush, entry.occurred_at)
      end
      flags[entry.id] = :check_time if entry.unsure?
    end
    return unless shush

    now - shush.occurred_at < LONGEST_SETTLE ? @live_shush = shush : flags[shush.id] = :never_stopped
  end

  def close(shush, time)
    if shush && time - shush.occurred_at > LONGEST_SETTLE
      flags[shush.id] = :too_long
    elsif shush
      spans << Span.new(shush.occurred_at, time, shush)
    end
    nil
  end

  def start_sleep(entry, previous, index)
    starts = entry.occurred_at.in_time_zone
    night = entry.sleep_kind ? entry.sleep_kind == "night" : night_sleep?(starts, previous, index)
    evening = self.class.minute_of(starts) >= 720
    date = night && !evening ? starts.to_date - 1 : starts.to_date
    @current = Sleep.new(entry, nil, night, date)
    sleeps << current
    ensure_day(date).then { night ? it.night : it.naps } << current
    @last = entry
  end

  def night_sleep?(starts, previous, index)
    minute = self.class.minute_of(starts)
    return true if minute >= baby.night_from || minute < baby.morning_from
    return true if previous&.night && starts - previous.ends_at < RESETTLE && minute < baby.morning_from + 120

    # An early bedtime: late in the day with the naps done, or an evening sleep that keeps going.
    naps = day(starts.to_date).naps.size
    return true if (naps >= 2 && minute >= baby.night_from - 45) || (naps >= 3 && minute >= baby.night_from - 120)
    return false if minute < baby.night_from - 120

    wake = entries[(index + 1)..].find(&:awake?)
    (wake&.occurred_at || now) - starts > 150.minutes
  end

  def find_mornings
    dates = days.keys + @lone_wakes.map(&:to_date) + [ now.to_date ]
    dates.flat_map { [ it, it + 1 ] }.uniq.each do |date|
      morning = morning_of(date)
      ensure_day(date).morning = morning if morning
    end
  end

  def morning_of(date)
    first_nap = day(date).naps.first&.starts_at
    if (last_sleep = day(date - 1).night.last)
      wake = last_sleep.ends_at&.in_time_zone or return
      after_dawn = wake.to_date == date && self.class.minute_of(wake) >= baby.morning_from
      stayed_up = now >= at(date, baby.morning_from) && now - wake > RESETTLE
      wake if after_dawn || first_nap&.>(wake) || stayed_up
    else
      @lone_wakes.find { it.to_date == date && self.class.minute_of(it).between?(baby.morning_from - 60, 629) && !first_nap&.<(it) }
    end
  end

  def find_today
    date = now.to_date
    last_sleep = sleeps.last
    if current.nil? && last_sleep&.night && now - last_sleep.ends_at < 6.hours && day(last_sleep.date + 1).morning != last_sleep.ends_at
      @night_wake = last_sleep
    end
    @today = if current&.night || @night_wake then last_sleep.date
    elsif day(date).morning || self.class.minute_of(now) >= baby.morning_from then date
    else date - 1
    end
  end

  def ensure_day(date) = days[date] ||= Day.new(date, [], [], nil)
end
