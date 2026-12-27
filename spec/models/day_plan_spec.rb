require "rails_helper"

RSpec.describe DayPlan do
  def plan(now) = described_class.for(read(now))
  def main(now) = plan(now).main

  it "suggests the first nap a window after morning wake, and gets longer through the day" do
    log("6:30" => "awake")
    shape = main("7:00")
    expect(shape).to have_attributes(naps: 3, window: 120, due_at: at("8:30"))
    awake = [ at("6:30"), *shape.upcoming.map(&:ends_at) ].zip([ *shape.upcoming.map(&:starts_at), shape.bedtime ]).map { (_2 - _1) / 60 }
    expect(awake).to eq([ 120, 135, 150, 165 ])
  end

  it "shortens the next window after a short nap" do
    log("7:00" => "awake", "9:00" => "asleep", "9:34" => "awake")
    expect(main("9:40")).to have_attributes(window: 120, due_at: at("11:34"), after_nap: 34)
  end

  it "doesn't after a nap that was long enough" do
    log("7:00" => "awake", "9:00" => "asleep", "9:45" => "awake")
    expect(main("9:50")).to have_attributes(window: 135, after_nap: nil)
  end

  it "protects one long nap: the second is long when the first wasn't" do
    log("7:00" => "awake", "9:00" => "asleep", "9:50" => "awake")
    second = main("10:00").upcoming.first
    expect((second.ends_at - second.starts_at) / 60).to eq(90)
  end

  it "moves the nap to now once the window has passed, and keeps when it was due" do
    log("7:00" => "awake")
    expect(main("9:30")).to have_attributes(due_at: at("9:00"))
    expect(main("9:30").upcoming.first.starts_at).to eq(at("9:30"))
  end

  it "suggests a 2-nap day only once the first nap is well overdue" do
    log("7:00" => "awake")
    expect(main("9:25").naps).to eq(3)
    expect(main("9:35").naps).to eq(2)
  end

  it "expects a sleeping baby to wake, never in the past" do
    log("7:00" => "awake", "9:00" => "asleep")
    expect(main("9:10")).to have_attributes(due_at: nil, nap_number: 1)
    expect(main("9:10").upcoming.first).to have_attributes(live: true, ends_at: at("10:00"))
    expect(main("11:00").upcoming.first.ends_at).to eq(at("11:05"))
  end

  it "goes to bedtime after the last nap" do
    log("7:00" => "awake", "9:00" => "asleep", "10:00" => "awake", "12:15" => "asleep", "13:45" => "awake", "16:15" => "asleep", "17:00" => "awake")
    expect(main("17:10")).to have_attributes(bedtime_next?: true, due_at: at("19:45"), bedtime: at("19:45"))
  end

  describe "two naps or three" do
    before { log("7:30" => "awake") }

    it "shows both when either would work, and suggests the usual one" do
      expect(plan("8:00").shapes.map(&:naps)).to eq([ 2, 3 ])
      expect(plan("8:00")).not_to be_picked
    end

    it "follows the parents' pick, for that day only" do
      Baby.current.choose_naps(2, on: LogHelpers::DAY)
      expect(plan("8:00")).to be_picked
      expect(main("8:00").naps).to eq(2)
      expect(Baby.current.chosen_naps_on(LogHelpers::DAY + 1)).to be_nil
    end
  end

  it "guesses how many naps came before when logging starts in the afternoon" do
    log("14:00" => "awake")
    expect(plan("14:10")).to have_attributes(earlier_naps: 2)
    expect(main("14:10").due_at).to eq(at("16:30"))
  end

  it "plans nothing at night, on a sick day, or with nothing logged" do
    expect(plan("9:00")).to be_nil
    log("7:00" => "awake")
    Baby.current.toggle_sick!
    expect(plan("9:00")).to be_nil
    Baby.current.toggle_sick!
    log("19:00" => "asleep")
    expect(plan("20:00")).to be_nil
  end

  describe "following her patterns" do
    before do
      (1..6).each { |ago| log_ordinary_day(LogHelpers::DAY - ago, first_window: 105) }
      log("7:00" => "awake")
    end

    it "uses her usual window once there are five days of it" do
      expect(main("7:10").window).to eq(105)
    end

    it "moves no more than 30 minutes from the setting" do
      Baby.current.update!(windows_3: [ 150, 150, 150, 165 ])
      expect(main("7:10").window).to eq(120)
    end

    it "keeps to the settings when turned off" do
      Baby.current.update!(follow_patterns: false)
      expect(main("7:10").window).to eq(120)
    end

    it "doesn't learn from sick days" do
      Baby.current.sick_spells.create!(started_at: at("-6 0:00"), ended_at: at("0:00"))
      expect(main("7:10").window).to eq(120)
    end
  end
end
