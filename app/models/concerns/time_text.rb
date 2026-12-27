# One way of writing times and lengths everywhere.
module TimeText
  def clock(time) = time.in_time_zone.strftime("%-l:%M %p")
  def bare_clock(time) = time.in_time_zone.strftime("%-l:%M")

  # Suggestions are rounded: she isn't that punctual.
  def nearest_five(time) = Time.zone.at((time.to_f / 300).round * 300)

  def duration(minutes)
    minutes = [ minutes.round, 0 ].max
    minutes < 60 ? "#{minutes}m" : format("%dh %02dm", *minutes.divmod(60))
  end
end
