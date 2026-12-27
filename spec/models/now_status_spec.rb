require "rails_helper"

RSpec.describe NowStatus do
  def status(now) = described_class.new(read(now))

  it "invites the first tap" do
    expect(status("9:00")).to have_attributes(headline: "Tap what she's doing now", elapsed: nil)
  end

  it "counts up to the nap, and never scolds once it has passed" do
    log("7:00" => "awake")
    expect(status("8:00")).to have_attributes(caption: "Awake", elapsed: "1h 00m", headline: "Next nap about 9:00 AM", slot: "2h 00m window", moon?: false)
    expect(status("8:52").headline).to eq("Nap window opening soon")
    expect(status("9:20").headline).to eq("Nap time, whenever she's ready")
  end

  it "says why a window is shorter" do
    log("7:00" => "awake", "9:00" => "asleep", "9:30" => "awake")
    expect(status("9:40").slot).to eq("Shorter window after a 30 min nap")
  end

  it "shows the nap under way" do
    log("7:00" => "awake", "9:00" => "asleep")
    expect(status("9:20")).to have_attributes(caption: "Asleep, nap 1 of 3", headline: "Up around 10:00 AM", slot: :place, moon?: true)
    expect(status("13:30").slot).to eq(:too_long)
  end

  it "follows the night" do
    log("7:00" => "awake", "19:00" => "asleep")
    expect(status("22:00")).to have_attributes(caption: "Asleep", headline: "No wakes so far")
    log("23:00" => "awake", "23:10" => %w[nurse pickup putdown])
    expect(status("23:15")).to have_attributes(caption: "Night wake 1", headline: "Down at 7:00 PM", slot: "Fed 11:10 PM", putdowns: 1)
    expect(status("23:15").settle.pickups).to eq(1)
    log("23:30" => "asleep")
    expect(status("23:40").headline).to eq("1 wake so far")
  end

  it "suggests nothing on a sick day" do
    log("7:00" => "awake")
    Baby.current.toggle_sick!
    expect(status("8:00")).to have_attributes(headline: "Sleep is sleep right now", plan: nil)
  end
end
