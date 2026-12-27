require "rails_helper"

RSpec.describe Baby do
  subject(:baby) { described_class.current }

  it "is always the same one" do
    expect(described_class.current).to eq(baby)
    expect { described_class.new.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "steps a setting within its limits" do
    baby.step("bedtime", 15)
    expect(baby.bedtime).to eq(1155)
    50.times { baby.step("bedtime", 15) }
    expect(baby.bedtime).to eq(1380)
  end

  it "steps one window and leaves the others" do
    baby.step("windows_3.1", -5)
    expect(baby.reload.windows_3).to eq([ 120, 130, 150, 165 ])
  end

  it "ignores a setting it doesn't have" do
    %w[id name windows_3 windows_3.9 windows_9.1 bedtime.1].each { |name| expect { baby.step(name, 5) }.not_to change { baby.reload.attributes } }
  end

  it "refuses windows that make no sense" do
    baby.windows_2 = [ 1, 2 ]
    expect(baby).not_to be_valid
  end

  it "tells her age in months" do
    baby.born_on = Date.new(2026, 1, 31)
    expect(baby.age(Date.new(2026, 2, 1))).to eq("newborn")
    expect(baby.age(Date.new(2026, 3, 30))).to eq("1 month")
    expect(baby.age(Date.new(2026, 7, 31))).to eq("6 months")
    expect(baby.age(Date.new(2025, 1, 1))).to be_nil
  end

  it "has a new version after any change to the log" do
    entry = create(:entry)
    before = baby.reload.version
    travel(1.second) { entry.update!(place: nil, unsure: true) }
    expect(baby.reload.version).not_to eq(before)
  end
end
