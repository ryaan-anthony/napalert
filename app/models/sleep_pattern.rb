# What she has actually been doing: her wake windows and nap lengths over the last 14 finished days, kept apart for
# 2-nap and 3-nap days. Sick days and windows cut short by a short nap don't count.
class SleepPattern
  DAYS = 14
  ENOUGH = 5
  LEEWAY = 30 # minutes a window may move from its setting
  LONG_NAP = 80

  def initialize(log, sick_spells: log.baby.sick_spells.to_a)
    @baby = log.baby
    @windows = Hash.new { |hash, key| hash[key] = [] }
    @naps = Hash.new { |hash, key| hash[key] = [] }
    learn(log, sick_spells) if @baby.follow_patterns
  end

  # Each window is at least as long as the one before it.
  def windows(naps)
    longest = 0
    @baby.windows(naps).each_with_index.map do |setting, index|
      usual = median(@windows[[ naps, index ]])
      window = usual ? usual.clamp(setting - LEEWAY, setting + LEEWAY) : setting
      longest = [ longest, (window / 5.0).round * 5 ].max
    end
  end

  # How long to expect a nap to last. The second is a long one if the first wasn't: one long nap a day is protected.
  def nap_length(naps, index, long_nap_done)
    usual = median(@naps[[ naps, index ]])
    return (usual || 90).clamp(90, 120) if index == 1 && !long_nap_done

    (usual || default_length(naps, index)).clamp(30, 120)
  end

  private

  def default_length(naps, index)
    if naps == 3 && index == 2 then 45
    elsif naps == 2 && index == 0 then 90
    else 60
    end
  end

  def learn(log, sick_spells)
    (1..DAYS).each do |ago|
      day, night = log.day(log.today - ago), log.night(log.today - ago)
      next unless day.morning && night&.bedtime_known? && day.naps.size.between?(2, 3) && day.naps.all?(&:ends_at)
      next if sick_spells.any? { it.overlaps?(day.morning, night.bedtime) }

      from, after_short = day.morning, false
      day.naps.each_with_index do |nap, index|
        length = nap.minutes(log.now)
        @windows[[ day.naps.size, index ]] << (nap.starts_at - from) / 60.0 unless after_short
        @naps[[ day.naps.size, index ]] << length
        after_short = length < @baby.short_nap
        from = nap.ends_at
      end
      @windows[[ day.naps.size, day.naps.size ]] << (night.bedtime - from) / 60.0 unless after_short
    end
  end

  def median(values)
    return if values.size < ENOUGH

    sorted, half = values.sort, values.size / 2
    values.size.odd? ? sorted[half] : (sorted[half - 1] + sorted[half]) / 2
  end
end
