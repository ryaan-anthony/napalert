require "rails_helper"

RSpec.describe "Taps", type: :request do
  let(:user) { create(:user) }

  before { sign_in(user) }

  def tap(kind, at: Time.current, id: SecureRandom.uuid, **extra)
    post taps_path, params: { tap: { kind:, at: (at.to_f * 1000).round, client_id: id, **extra } }, as: :json
    response.parsed_body if response.body.present?
  end

  it "logs a tap at the moment it was made, by whoever made it" do
    tapped_at = 4.minutes.ago
    expect(tap("pickup", at: tapped_at)["toast"]).to include("text" => a_string_starting_with("Pick-up, "), "undo" => [ Entry.sole.id ])
    expect(Entry.sole).to have_attributes(user:, occurred_at: be_within(0.01).of(tapped_at))
  end

  it "saves a tap sent twice once" do
    2.times { tap("pickup", id: "same") }
    expect(Entry.count).to eq(1)
  end

  it "never logs into the future, even from a phone with a fast clock" do
    tap("pickup", at: 3.minutes.from_now)
    expect(Entry.sole.occurred_at).to be <= Time.current
  end

  it "takes an exact time from the earlier sheet" do
    time = 2.hours.ago.in_time_zone
    tap("formula", local_time: time.strftime("%Y-%m-%dT%H:%M"), ounces: 3)
    expect(Entry.sole).to have_attributes(occurred_at: time.change(sec: 0), ounces: 3)
  end

  it "ignores the second parent tapping for the same waking" do
    tap("awake", at: 2.minutes.ago)
    expect(tap("awake")["toast"]["text"]).to start_with("Already logged at")
    expect(Entry.count).to eq(1)
  end

  it "asks about the missing one when she was already awake" do
    tap("awake", at: 3.hours.ago)
    expect(tap("awake")["sheet"]).to start_with("/missed_entries/new?")
    expect(Entry.count).to eq(1)
  end

  it "starts one shush-pat at a time" do
    tap("shush_start", at: 5.minutes.ago)
    expect(tap("shush_start")["toast"]["text"]).to start_with("Already going since")
    tap("shush_stop")
    expect(Entry.pluck(:kind)).to eq(%w[shush_start shush_stop])
  end

  it "tells the other parent about sleep, and about nothing else" do
    expect { tap("pickup") }.not_to have_enqueued_job(PartnerPushJob)
    expect { tap("asleep") }.to have_enqueued_job(PartnerPushJob)
  end

  it "refuses nonsense" do
    tap("sang")
    expect(response).to have_http_status(:unprocessable_content)
    post taps_path, params: { tap: { kind: "pickup", at: "soon", client_id: "x" } }, as: :json
    expect(response).to have_http_status(:bad_request)
  end

  it "offers to log each kind earlier" do
    get new_tap_path(kind: "formula")
    expect(response.body).to include("Formula earlier", "min ago", "3 oz")
    get new_tap_path(kind: "sang")
    expect(response).to have_http_status(:not_found)
  end

  it "answers a signed-out phone with 401, so it keeps the tap" do
    allow_any_instance_of(ApplicationController).to receive(:current_user).and_return(nil)
    allow_any_instance_of(ApplicationController).to receive(:require_authentication).and_call_original
    tap("pickup")
    expect(response).to have_http_status(:unauthorized)
  end
end
