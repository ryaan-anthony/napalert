require "csv"

# All of it, any time. The JSON can be imported again.
class EntryExport
  COLUMNS = %w[time utc event place oz sleep_kind unsure logged_by].freeze

  def initialize(baby)
    @entries = baby.entries.kept.in_order.includes(:user)
  end

  def csv
    CSV.generate do |csv|
      csv << COLUMNS
      @entries.each do |entry|
        csv << [ entry.occurred_at.in_time_zone.strftime("%Y-%m-%d %H:%M"), entry.occurred_at.utc.iso8601, entry.kind, entry.place, entry.ounces&.to_f,
                 entry.sleep_kind, ("yes" if entry.unsure?), plain(entry.user&.first_name) ]
      end
    end
  end

  def json
    JSON.pretty_generate(events: @entries.map do |entry|
      { id: entry.client_id, type: entry.kind, t: (entry.occurred_at.to_f * 1000).round, place: entry.place, kind: entry.sleep_kind,
        oz: entry.ounces&.to_f, unsure: entry.unsure? || nil, by: entry.user&.first_name }.compact
    end)
  end

  private

  # A spreadsheet runs a cell that starts like a formula.
  def plain(text) = text&.sub(/\A(?=[=+\-@\t\r])/, "'")
end
