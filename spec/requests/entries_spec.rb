require "rails_helper"

RSpec.describe "Entries", type: :request do
  let(:user) { create(:user) }
  let(:entry) { create(:entry, kind: "asleep", occurred_at: 2.hours.ago) }

  before { sign_in(user) }

  def local(time) = time.in_time_zone.strftime("%Y-%m-%dT%H:%M")

  it "adds one by hand" do
    get new_entry_path(date: Date.yesterday)
    expect(response.body).to include("Add to the log")
    post entries_path, params: { entry: { kind: "formula", local_time: local(1.day.ago), ounces: 5, place: "crib" } }
    expect(Entry.sole).to have_attributes(kind: "formula", ounces: 5, place: nil, user:)
  end

  it "edits one, but not into something else" do
    get edit_entry_path(entry)
    expect(response.body).to include("Not sure of the time", "Night sleep")
    patch entry_path(entry), params: { entry: { local_time: local(3.hours.ago), place: "car", unsure: "1", kind: "nurse" } }, as: :turbo_stream
    expect(entry.reload).to have_attributes(kind: "asleep", place: "car", unsure: true)
    expect(response.body).to include("Saved", 'action="refresh"')
    expect(flash).to be_empty
  end

  it "shows what's wrong" do
    patch entry_path(entry), params: { entry: { local_time: local(1.day.from_now) } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("That time hasn&#39;t happened yet")
  end

  it "sets and clears where she is sleeping with a tap" do
    patch place_entry_path(entry), params: { place: "crib" }
    expect(entry.reload.place).to eq("crib")
    patch place_entry_path(entry), params: { place: "crib" }
    expect(entry.reload.place).to be_nil
  end

  it "deletes, and brings back" do
    delete entry_path(entry)
    expect(Entry.kept).to be_empty
    post restore_entries_path, params: { ids: [ entry.id ] }, as: :json
    expect(Entry.kept).to eq([ entry ])
    post undo_entries_path, params: { ids: [ entry.id ] }, as: :json
    expect(Entry.kept).to be_empty
  end

  describe "export and import" do
    let(:file) { ->(text) { Rack::Test::UploadedFile.new(StringIO.new(text), "application/json", original_filename: "log.json") } }

    before { create(:entry, user: create(:user, name: "=Sam Sample"), kind: "formula", ounces: 4, occurred_at: Time.zone.local(2026, 12, 10, 9, 30)) }

    it "writes a CSV a spreadsheet can't be tricked by" do
      get export_entries_path(format: :csv)
      expect(response.body.lines.last.strip).to eq("2026-12-10 09:30,2026-12-10T14:30:00Z,formula,,4.0,,,'=Sam")
    end

    it "reads back what it wrote, once" do
      get export_entries_path(format: :json)
      exported = response.body
      Entry.delete_all
      2.times { post import_entries_path, params: { file: file[exported] } }
      expect(Entry.sole).to have_attributes(kind: "formula", ounces: 4, occurred_at: Time.zone.local(2026, 12, 10, 9, 30))
    end

    it "reads the artifact's export" do
      text = { settings: { name: "x" }, events: [ { id: "mabc", type: "asleep", t: 1_797_000_000_000, by: "u1", place: "crib", kind: "nap" } ] }.to_json
      post import_entries_path, params: { file: file[text] }
      expect(Entry.find_by(client_id: "mabc")).to have_attributes(kind: "asleep", place: "crib", sleep_kind: "nap", user: nil)
    end

    it "imports all of a file or none of it" do
      [ "not json", "{}", [ { id: "a", type: "nurse", t: 1_797_000_000_000 }, { id: "b", type: "sang", t: 1 } ].to_json, [ 1 ].to_json ].each do |text|
        expect { post import_entries_path, params: { file: file[text] } }.not_to change(Entry, :count)
      end
      expect { post import_entries_path }.not_to change(Entry, :count)
    end
  end
end
