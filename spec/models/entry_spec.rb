require "rails_helper"

RSpec.describe Entry do
  it "keeps only the details that suit its kind" do
    entry = create(:entry, kind: "nurse", place: "crib", ounces: 4, sleep_kind: "nap")
    expect(entry).to have_attributes(place: nil, ounces: nil, sleep_kind: nil)
  end

  it "keeps its seconds when the time isn't changed" do
    entry = create(:entry, occurred_at: Time.zone.local(2026, 12, 10, 9, 30, 42))
    entry.local_time = "2026-12-10T09:30"
    expect(entry.occurred_at.sec).to eq(42)
    entry.local_time = "2026-12-10T09:31"
    expect(entry.occurred_at).to eq(Time.zone.local(2026, 12, 10, 9, 31))
  end

  it "refuses a time that is missing, nonsense or yet to come" do
    expect(build(:entry, local_time: "tomorrow-ish")).not_to be_valid
    expect(build(:entry, occurred_at: 1.hour.from_now)).not_to be_valid
    expect(build(:entry, kind: "sang")).not_to be_valid
  end

  it "writes ounces plainly" do
    expect(build(:entry, kind: "formula", ounces: 4).ounces_text).to eq("4 oz")
    expect(build(:entry, kind: "formula", ounces: 2.5).ounces_text).to eq("2.5 oz")
  end
end
