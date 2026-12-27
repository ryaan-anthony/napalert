require "rails_helper"

RSpec.describe Progress do
  subject(:progress) { described_class.new(SleepLog.recent(Baby.current, now: at("8:00"), days: described_class::DAYS)) }

  it "compares this week's pick-ups with last week's" do
    (1..14).each { |ago| log_ordinary_day(LogHelpers::DAY - ago, pickups: ago > 6 ? 3 : 1) }
    log("7:00" => "awake")
    expect(progress.pickups(false).first).to eq([ LogHelpers::DAY - 14, 3.0 ])
    expect(progress.headline(false)).to eq("1.0 pick-ups at bedtime, from 3.0 the week before")
    expect(progress.headline(true)).to start_with("1.0 pick-ups a night")
    expect(progress.week.map(&:change)).to include("↓ from 3.0", "→ same as the week before")
  end

  it "makes do with a first week, and with nothing" do
    expect(progress).not_to be_any
    expect(progress.headline(false)).to eq("Pick-ups at bedtime")
    log_ordinary_day(LogHelpers::DAY - 1, pickups: 2)
    log("7:00" => "awake")
    fresh = described_class.new(read("8:00"))
    expect(fresh.headline(false)).to eq("2.0 pick-ups at bedtime")
    expect(fresh.week.map(&:change).uniq).to eq([ "No earlier week yet" ])
  end
end
