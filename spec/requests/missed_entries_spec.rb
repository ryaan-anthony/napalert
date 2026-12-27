require "rails_helper"

RSpec.describe "Missed entries", type: :request do
  before do
    sign_in(create(:user))
    create(:entry, kind: "awake", occurred_at: 3.hours.ago)
  end

  let(:now) { (Time.current.to_f * 1000).round }

  it "asks when she fell asleep, with quick answers" do
    get new_missed_entry_path(kind: "awake", at: now, client_id: "a")
    expect(response.body).to include("When did she fall asleep?", "45 min ago", "Log both")
  end

  it "logs both" do
    post missed_entries_path, params: { kind: "awake", at: now, client_id: "a", ago: 45 }
    expect(Entry.kept.in_order.pluck(:kind)).to eq(%w[awake asleep awake])
    expect(Entry.find_by(kind: "asleep").occurred_at).to be_within(1).of(45.minutes.ago)
  end

  it "only takes a time in the gap" do
    post missed_entries_path, params: { kind: "awake", at: now, client_id: "a", local_time: 5.hours.ago.in_time_zone.strftime("%Y-%m-%dT%H:%M") }
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Pick a time between")
    expect(Entry.count).to eq(1)
  end

  it "steps aside when the other parent has sorted it out" do
    create(:entry, kind: "asleep", occurred_at: 1.hour.ago)
    get new_missed_entry_path(kind: "awake", at: now, client_id: "a")
    expect(flash[:toast]["text"] || flash[:toast][:text]).to eq("That's already sorted out")
    get new_missed_entry_path(kind: "nurse", at: now)
    expect(response).to have_http_status(:not_found)
  end
end
