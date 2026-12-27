require "rails_helper"

RSpec.describe SleepLog do
  describe "days" do
    it "runs from morning wake to morning wake, so a 2 AM wake belongs to the evening before" do
      log("7:00" => "awake", "9:00" => "asleep", "10:00" => "awake", "19:00" => "asleep", "+1 2:00" => "awake", "+1 2:05" => "nurse", "+1 2:20" => "asleep", "+1 6:45" => "awake")
      result = read("+1 8:00")

      expect(result.today).to eq(LogHelpers::DAY + 1)
      expect(result.day(LogHelpers::DAY)).to have_attributes(morning: at("7:00"))
      expect(result.day(LogHelpers::DAY).naps.size).to eq(1)
      expect(result.day(LogHelpers::DAY + 1).morning).to eq(at("+1 6:45"))
      expect(result.entries_on(LogHelpers::DAY).map(&:kind)).to eq(%w[awake asleep awake asleep awake nurse asleep])
    end

    it "stays on the same night while she is up at 2 AM" do
      log("19:00" => "asleep", "+1 2:00" => "awake")
      result = read("+1 2:10")
      expect(result).to be_up_at_night
      expect(result.today).to eq(LogHelpers::DAY)
    end

    it "takes an early waking as morning once she has stayed up" do
      log("19:00" => "asleep", "+1 5:30" => "awake")
      expect(read("+1 5:50")).to be_up_at_night
      expect(read("+1 6:20").day(LogHelpers::DAY + 1).morning).to eq(at("+1 5:30"))
    end

    it "counts back to sleep soon after dawn as the same night" do
      log("19:00" => "asleep", "+1 6:05" => "awake", "+1 6:30" => "asleep", "+1 7:30" => "awake")
      result = read("+1 8:00")
      expect(result.day(LogHelpers::DAY + 1)).to have_attributes(morning: at("+1 7:30"), naps: [])
      expect(result.night(LogHelpers::DAY).wakes.size).to eq(1)
    end

    it "keeps to the clock on the night the clocks change" do
      day = Date.new(2026, 10, 31) # clocks go back at 2 AM on November 1
      log({ "19:00" => "asleep", "+1 7:00" => "awake" }, day:)
      night = described_class.recent(Baby.current, now: at("+1 8:00", day:)).night(day)
      expect(night.minutes).to eq(13 * 60)
    end
  end

  describe "naps and nights" do
    it "treats an early bedtime as night once the naps are done" do
      log("7:00" => "awake", "9:00" => "asleep", "10:00" => "awake", "12:00" => "asleep", "13:00" => "awake", "17:20" => "asleep")
      expect(read("17:30").current.night).to be(true)
    end

    it "treats an evening sleep that keeps going as night" do
      log("7:00" => "awake", "9:00" => "asleep", "10:00" => "awake", "16:30" => "asleep")
      expect(read("17:30").current.night).to be(false)
      expect(read("19:30").current.night).to be(true)
    end

    it "lets a parent say which it was" do
      log("7:00" => "awake", "18:10" => "asleep", "18:40" => "awake")
      Entry.find_by(kind: "asleep").update!(sleep_kind: "nap")
      expect(read("18:50").day(LogHelpers::DAY).naps.size).to eq(1)
    end
  end

  describe "a night" do
    before do
      log("17:00" => "awake", "18:40" => "shush_start", "18:45" => %w[pickup pickup], "18:55" => "shush_stop", "19:00" => "asleep",
          "23:00" => "awake", "23:01" => "shush_start", "23:05" => "pickup", "23:10" => "nurse", "23:20" => "asleep", "+1 6:20" => "awake")
    end

    it "measures bedtime, each wake and the whole night" do
      night = read("+1 8:00").night(LogHelpers::DAY)
      expect(night).to have_attributes(bedtime: at("19:00"), morning: at("+1 6:20"), minutes: 660, longest: 420, pickups: 3)
      expect(night.bedtime_settle).to have_attributes(minutes: 15, pickups: 2)
      expect(night.wakes.sole).to have_attributes(minutes: 20)
      # Falling asleep ends a shush-pat nobody stopped.
      expect(night.wakes.sole.settle).to have_attributes(minutes: 19, pickups: 1)
      expect(night.wakes.sole.settle.feeds.map(&:kind)).to eq(%w[nurse])
    end

    it "has no bedtime when logging began part-way through" do
      log({ "2:00" => "asleep", "7:00" => "awake" }, day: LogHelpers::DAY - 5)
      expect(described_class.recent(Baby.current, now: at("+1 8:00")).night(LogHelpers::DAY - 6)).not_to be_bedtime_known
    end
  end

  describe "things to check" do
    def flags(now) = read(now).then { |log| log.entries.filter_map { log.flags[it.id] } }

    it "points out a missed wake-up and a missed sleep, and carries on from the first" do
      log("7:00" => "awake", "8:00" => "awake", "9:00" => "asleep", "9:30" => "asleep")
      expect(flags("10:00")).to eq(%i[missed_sleep missed_wake])
      expect(read("10:00").current.starts_at).to eq(at("9:00"))
      expect(read("10:00").state_at(at("8:30")).occurred_at).to eq(at("7:00"))
    end

    it "points out an unsure time and a shush-pat left running" do
      log("7:00" => "awake", "8:00" => "shush_start")
      Entry.find_by(kind: "awake").update!(unsure: true)
      expect(read("8:30").live_shush).to be_present
      expect(flags("10:30")).to eq(%i[check_time never_stopped])
    end

    it "leaves out a shush-pat stopped hours later" do
      log("7:00" => "awake", "8:00" => "shush_start", "11:00" => "shush_stop")
      expect(flags("11:30")).to eq(%i[too_long])
      expect(read("11:30").settle(at("7:00"), at("11:00")).minutes).to eq(0)
    end
  end

  it "has nothing to say about an empty log" do
    expect(read("9:00")).to have_attributes(any?: false, asleep?: false, night?: false, nights: [])
  end
end
