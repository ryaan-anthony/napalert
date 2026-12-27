class Baby < ApplicationRecord
  # Setting => allowed range. Times of day are minutes after midnight.
  LIMITS = {
    bedtime: 900..1380, usual_naps: 2..3, short_nap: 15..90, short_nap_cut: 0..60,
    day_sleep_guide: 60..480, morning_from: 180..600, night_from: 900..1320
  }.freeze
  WINDOW_LIMIT = 30..420

  has_many :entries, dependent: :destroy
  has_many :sick_spells, dependent: :destroy

  validates :name, length: { maximum: 40 }
  LIMITS.each { |name, range| validates name, numericality: { only_integer: true, in: range } }
  validate :windows_are_sensible

  def self.current = first || create_or_find_by!(singleton: true)

  # Changes whenever anything on screen might: entries and sick spells touch their baby.
  def version = updated_at.to_fs(:usec)

  def windows(naps) = naps == 2 ? windows_2 : windows_3

  # A stepper on the settings page: "bedtime", or "windows_3.0" for the first window of a 3-nap day.
  def step(setting, by)
    name, index = setting.to_s.split(".")
    if %w[windows_2 windows_3].include?(name) && index.to_s.match?(/\A\d\z/) && self[name][index.to_i]
      values = self[name].dup
      values[index.to_i] = (values[index.to_i] + by).clamp(WINDOW_LIMIT)
      update(name => values)
    elsif LIMITS.key?(name.to_sym) && index.nil?
      update(name => (self[name] + by).clamp(LIMITS[name.to_sym]))
    end
  end

  # Picks today's shape, or goes back to the suggestion when it was already picked.
  def choose_naps(naps, on:)
    picked = chosen_on == on && chosen_naps == naps
    update!(chosen_on: on, chosen_naps: picked ? nil : naps)
  end

  def chosen_naps_on(date) = (chosen_naps if chosen_on == date)

  def sick? = sick_spells.open.exists?

  def toggle_sick!
    spell = sick_spells.open.first
    spell ? spell.update!(ended_at: Time.current) : sick_spells.create!(started_at: Time.current)
  end

  def age(today = Date.current)
    return if born_on.nil? || born_on > today

    months = (today.year - born_on.year) * 12 + today.month - born_on.month - (today.day < born_on.day ? 1 : 0)
    months.zero? ? "newborn" : "#{months} #{"month".pluralize(months)}"
  end

  private

  def windows_are_sensible
    { windows_2: 3, windows_3: 4 }.each do |name, size|
      values = self[name]
      errors.add(name, :invalid) unless values&.size == size && values.all? { WINDOW_LIMIT.cover?(it) }
    end
  end
end
