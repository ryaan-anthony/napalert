# While one is open, nothing is suggested, and its days don't count towards her patterns.
class SickSpell < ApplicationRecord
  belongs_to :baby, touch: true

  scope :open, -> { where(ended_at: nil) }

  def overlaps?(from, to) = started_at < to && (ended_at.nil? || ended_at > from)
end
