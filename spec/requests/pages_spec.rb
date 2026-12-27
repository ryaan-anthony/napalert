require "rails_helper"

RSpec.describe "Pages", type: :request do
  let(:user) { create(:user) }

  before { sign_in(user) }

  it "shows every page with nothing logged" do
    [ root_path, day_path, progress_path, settings_path ].each do |path|
      get path
      expect(response).to have_http_status(:ok), path
    end
  end

  context "with a week of it" do
    before do
      travel_to(at("10:30"))
      (1..7).each { |ago| log_ordinary_day(LogHelpers::DAY - ago, pickups: ago) }
      log("7:00" => "awake", "7:10" => "nurse", "9:00" => "asleep", "9:50" => "awake")
    end

    it "plans the day" do
      get root_path
      expect(response.body).to include("Next nap about 12:05 PM", "3-nap day", "Nursed", "3h 20m ago")
      expect(response.body).to include(Baby.current.version)
    end

    it "shows a night" do
      travel_to(at("21:00"))
      log("19:00" => "asleep")
      get root_path
      expect(response.body).to include("Tonight", "No wakes so far", "Co-sleep")
    end

    it "shows any day, up to today" do
      get day_path(LogHelpers::DAY - 1)
      expect(response.body).to include("Wednesday, Dec 9", "Shush-pat started", "up 20m", "3h 15m")
      get day_path(LogHelpers::DAY + 1)
      expect(response).to redirect_to(day_path)
      get day_path("2026-13-45")
      expect(response).to redirect_to(day_path)
    end

    it "charts progress" do
      get progress_path
      expect(response.body).to include("3.5 pick-ups at bedtime, from 7.0 the week before", "Every night")
      get progress_path(pickups: "night")
      expect(response.body).to include("3.5 pick-ups a night")
    end
  end

  it "tells open pages when something changed" do
    get version_path
    before = response.body
    travel(1.second) { create(:entry) }
    get version_path
    expect(response.body).not_to eq(before)
  end

  it "allows only its own scripts" do
    get root_path
    expect(response.headers["Content-Security-Policy"]).to match(/script-src 'self' 'nonce-[^']+';/)
  end

  it "installs as an app" do
    get "/manifest.json"
    expect(response.parsed_body).to include("display" => "standalone")
    get "/service-worker.js"
    expect(response.body).to include("showNotification")
  end
end
