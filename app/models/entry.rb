# One tap. Everything else (naps, nights, windows) is worked out from these by SleepLog.
class Entry < ApplicationRecord
  KINDS = {
    "asleep" => "Fell asleep", "awake" => "Woke up", "shush_start" => "Shush-pat started", "shush_stop" => "Shush-pat stopped",
    "pickup" => "Pick-up", "putdown" => "Put-down", "nurse" => "Nursed", "formula" => "Formula"
  }.freeze
  PLACES = { "crib" => "Crib", "contact" => "Contact", "cosleep" => "Co-sleep", "car" => "Car", "swing" => "Swing" }.freeze
  SLEEP_KINDS = { "nap" => "Nap", "night" => "Night sleep" }.freeze

  belongs_to :baby, touch: true
  belongs_to :user, optional: true

  scope :kept, -> { where(deleted_at: nil) }
  scope :in_order, -> { order(:occurred_at, :id) }

  normalizes :place, :sleep_kind, with: -> { it.presence }
  before_validation { self.client_id ||= SecureRandom.uuid }
  before_validation :drop_details_of_other_kinds

  validates :client_id, presence: true, uniqueness: true, length: { maximum: 80 }
  validates :kind, inclusion: { in: KINDS.keys }
  validates :occurred_at, presence: true
  validates :place, inclusion: { in: PLACES.keys }, allow_nil: true
  validates :sleep_kind, inclusion: { in: SLEEP_KINDS.keys }, allow_nil: true
  validates :ounces, numericality: { greater_than: 0, less_than_or_equal_to: 20 }, allow_nil: true
  validate :has_happened

  KINDS.each_key { |name| define_method(:"#{name}?") { kind == name } }

  def label = KINDS.fetch(kind)
  def sleep? = asleep? || awake?
  def feed? = nurse? || formula?
  def ounces_text = (ounces && "#{ounces.to_s("F").delete_suffix(".0")} oz")

  # What <input type="datetime-local"> shows. It drops the seconds, so an untouched time keeps its own.
  def local_time = occurred_at&.in_time_zone&.strftime("%Y-%m-%dT%H:%M")

  def local_time=(value)
    return if value == local_time

    self.occurred_at = Time.zone.strptime(value.to_s, "%Y-%m-%dT%H:%M")
  rescue ArgumentError
    self.occurred_at = nil
  end

  private

  def drop_details_of_other_kinds
    self.place = self.sleep_kind = nil unless asleep?
    self.ounces = nil unless formula?
  end

  def has_happened
    errors.add(:occurred_at, "hasn't happened yet") if occurred_at&.>(1.minute.from_now)
  end
end
