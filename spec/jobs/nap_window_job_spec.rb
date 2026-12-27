require "rails_helper"

RSpec.describe NapWindowJob do
  let(:sender) { instance_double(PushSender, deliver_to: nil) }
  let!(:wants) { create(:user) }

  before do
    create(:user, notify_nap_window: false)
    allow(PushSender).to receive(:new).and_return(sender)
    log("7:00" => "awake") # the first window is 2 hours
  end

  def run(time) = travel_to(at(time)) { described_class.perform_now }

  it "tells whoever wants to know, once, in the 10 minutes before" do
    run("8:45")
    expect(PushSender).not_to have_received(:new)
    %w[8:50 8:51 8:59].each { run(it) }
    expect(PushSender).to have_received(:new).once.with(title: "Nap window opening soon", body: "Around 9:00 AM", tag: "window")
    expect(sender).to have_received(:deliver_to).once.with([ wants ])
  end

  it "alerts again for the next window, and names bedtime" do
    run("8:51")
    log("9:00" => "asleep", "10:00" => "awake", "12:15" => "asleep", "13:45" => "awake", "16:15" => "asleep", "17:00" => "awake")
    run("19:36")
    expect(PushSender).to have_received(:new).with(hash_including(title: "Bedtime window opening soon"))
  end

  it "says nothing while she sleeps, late, or on a sick day" do
    run("9:05")
    Baby.current.toggle_sick!
    run("8:55")
    Baby.current.toggle_sick!
    log("8:30" => "asleep")
    run("8:55")
    expect(PushSender).not_to have_received(:new)
  end
end
