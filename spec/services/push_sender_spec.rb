require "rails_helper"

RSpec.describe PushSender do
  subject(:send_it) { described_class.new(title: "Nap", body: "Soon", tag: "window").deliver_to(User.all) }

  let(:user) { create(:user) }
  let(:environment) { { "ALLOWED_EMAILS" => user.email, "VAPID_PUBLIC_KEY" => "public", "VAPID_PRIVATE_KEY" => "private", "VAPID_SUBJECT" => "https://sleep.example.com" } }
  let!(:devices) { create_list(:push_subscription, 2, user:) }

  before { stub_const("ENV", ENV.to_h.merge(environment)) }

  def error(type, code) = type.new(instance_double(Net::HTTPResponse, code:, body: "", inspect: code), "push.example.com")

  it "sends to every device" do
    allow(WebPush).to receive(:payload_send)
    send_it
    expect(WebPush).to have_received(:payload_send).twice.with(hash_including(message: a_string_including("Nap"), urgency: "high"))
  end

  it "forgets a device that is gone, and still sends to the rest" do
    allow(WebPush).to receive(:payload_send).with(hash_including(endpoint: devices.first.endpoint)).and_raise(error(WebPush::ExpiredSubscription, "410"))
    allow(WebPush).to receive(:payload_send).with(hash_including(endpoint: devices.last.endpoint))
    send_it
    expect(PushSubscription.all).to eq([ devices.last ])
  end

  it "reports a push service that refuses, and carries on after a network error" do
    calls = [ error(WebPush::Unauthorized, "403"), Errno::ECONNRESET.new ]
    allow(WebPush).to receive(:payload_send) { raise calls.shift }
    allow(Rails.error).to receive(:report)
    expect { send_it }.not_to raise_error
    expect(Rails.error).to have_received(:report).once
    expect(PushSubscription.count).to eq(2)
  end

  it "sends nothing to someone no longer allowed in, or without keys" do
    allow(WebPush).to receive(:payload_send)
    stub_const("ENV", ENV.to_h.merge("ALLOWED_EMAILS" => "someone@example.com"))
    described_class.new(title: "a", body: "b", tag: "c").deliver_to(User.all)
    stub_const("ENV", ENV.to_h.merge(environment, "VAPID_SUBJECT" => ""))
    described_class.new(title: "a", body: "b", tag: "c").deliver_to(User.all)
    expect(WebPush).not_to have_received(:payload_send)
  end
end
