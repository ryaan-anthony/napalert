# Reads the JSON this app exports, which is also what the first version (a Claude artifact) exports. Entries already here are
# left alone, so importing a file twice adds nothing.
class EntryImport
  Unreadable = Class.new(StandardError)
  MAX_ENTRIES = 50_000

  def initialize(baby, text)
    @baby, @text = baby, text.to_s
  end

  def call
    rows = events.map { row(it) }
    raise Unreadable, "That file has an entry this app can't read, so nothing was imported" unless rows.all?

    known = @baby.entries.pluck(:client_id).to_set
    rows = rows.uniq(&:client_id).reject { known.include?(it.client_id) }
    Entry.transaction do
      rows.each_slice(1000) { |slice| Entry.insert_all!(slice.map { it.attributes.except("id") }) }
      @baby.touch if rows.any?
    end
    rows.size
  end

  private

  def events
    data = JSON.parse(@text.dup.force_encoding(Encoding::UTF_8).delete_prefix("\uFEFF"))
    list = data.is_a?(Hash) ? data["events"] : data
    raise Unreadable, "Choose a JSON file exported from NapAlert" unless list.is_a?(Array) && list.size <= MAX_ENTRIES

    list
  rescue JSON::ParserError, ArgumentError
    raise Unreadable, "Choose a JSON file exported from NapAlert"
  end

  def row(event)
    return unless event.is_a?(Hash) && event["t"].is_a?(Numeric) && event["id"].is_a?(String)

    now = Time.current
    entry = @baby.entries.build(client_id: event["id"], kind: event["type"].to_s, occurred_at: Time.zone.at(event["t"] / 1000.0), place: event["place"],
                                sleep_kind: event["kind"], ounces: event["oz"], unsure: event["unsure"].present?, created_at: now, updated_at: now)
    entry.valid? || entry.errors.attribute_names == [ :client_id ] ? entry : nil
  rescue RangeError, FloatDomainError
    nil
  end
end
