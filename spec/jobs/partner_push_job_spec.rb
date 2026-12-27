require "rails_helper"

RSpec.describe PartnerPushJob do
  let(:sender) { instance_double(PushSender, deliver_to: nil) }
  let!(:tapper) { create(:user, name: "Alex Sample") }
  let!(:other) { create(:user) }

  before { allow(PushSender).to receive(:new).and_return(sender) }

  def run(time, later: 0, **attributes)
    entry = create(:entry, user: tapper, kind: "asleep", occurred_at: at(time), **attributes)
    travel_to(at(time) + later) { described_class.perform_now(entry) }
  end

  it "tells the other parent by day" do
    run("9:00")
    expect(PushSender).to have_received(:new).with(title: "Baby fell asleep", body: "9:00 AM, Alex", tag: "sleep")
    expect(sender).to have_received(:deliver_to).with([ other ])
  end

  it "only wakes them at night if they asked for it" do
    run("2:00")
    expect(sender).to have_received(:deliver_to).with([])
    other.update!(notify_partner_night: true)
    run("3:00", kind: "awake")
    expect(sender).to have_received(:deliver_to).with([ other ])
  end

  it "tells everyone about an entry whose parent is unknown" do
    entry = create(:entry, user: nil, kind: "asleep", occurred_at: at("9:00"))
    travel_to(at("9:01")) { described_class.perform_now(entry) }
    expect(sender).to have_received(:deliver_to).with(contain_exactly(tapper, other))
  end

  it "keeps quiet about something undone or long past" do
    run("9:00", later: 20.minutes)
    run("9:00", deleted_at: Time.current)
    expect(PushSender).not_to have_received(:new)
  end
end
