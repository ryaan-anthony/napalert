# The fading, over time. A rough night is one dot; the line is the 7-night average.
class Progress
  include TimeText
  DAYS = 70
  Row = Struct.new(:label, :value, :change)

  attr_reader :log

  def initialize(log)
    @log = log
  end

  def nights = @nights ||= log.nights.select(&:bedtime_known?)
  def finished = @finished ||= nights.select(&:finished?)
  def any? = nights.any?

  def pickups(whole_night) = whole_night ? series(finished, &:pickups) : series(nights) { it.bedtime_settle.pickups }
  def settling = series(nights) { it.bedtime_settle.minutes }
  def longest = series(finished, &:longest)
  def wakes = series(finished) { it.wakes.size }

  def headline(whole_night)
    where = whole_night ? "a night" : "at bedtime"
    this_week, last_week = weeks(pickups(whole_night)).map { it&.round(1) }
    if this_week.nil? then "Pick-ups #{where}"
    elsif last_week.nil? then "#{this_week} pick-ups #{where}"
    elsif this_week == last_week then "Pick-ups #{where} steady at #{this_week}"
    else "#{this_week} pick-ups #{where}, from #{last_week} the week before"
    end
  end

  def week
    [
      row("Pick-ups at bedtime", pickups(false)) { it.round(1).to_s },
      row("Settling at bedtime", settling) { duration(it) },
      row("Longest night stretch", longest) { duration(it) },
      row("Night wakes", wakes) { it.round(1).to_s },
      row("Daytime sleep", day_sleep) { duration(it) }
    ]
  end

  private

  def series(nights) = nights.map { [ it.date, yield(it).to_f.round(1) ] }

  def day_sleep
    log.days.values.select { it.date < log.today && it.naps.any? }.map { [ it.date, log.day_sleep(it.date) ] }
  end

  # Averages for the last seven nights and the seven before.
  def weeks(points)
    (0..1).map do |ago|
      values = points.filter_map { |date, value| value if (log.today - date).to_i.between?(ago * 7, ago * 7 + 6) }
      values.sum / values.size.to_f if values.any?
    end
  end

  def row(label, points)
    this_week, last_week = weeks(points)
    now, before = this_week && yield(this_week), last_week && yield(last_week)
    change = if now.nil? || before.nil? then "No earlier week yet"
    elsif now == before then "→ same as the week before"
    else "#{this_week > last_week ? "↑" : "↓"} from #{before}"
    end
    Row.new(label, now || "–", change)
  end
end
