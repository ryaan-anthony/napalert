require "rails_helper"

RSpec.describe "Settings", type: :request do
  let(:user) { create(:user) }

  before { sign_in(user) }

  it "saves the baby's details" do
    patch settings_path, params: { baby: { name: "Sample", born_on: "2026-06-01" } }
    expect(Baby.current).to have_attributes(name: "Sample", born_on: Date.new(2026, 6, 1))
  end

  it "steps a setting by no more than a step" do
    patch step_settings_path, params: { setting: "windows_3.0", by: 5 }
    patch step_settings_path, params: { setting: "bedtime", by: 5000 }
    expect(Baby.current).to have_attributes(windows_3: [ 125, 135, 150, 165 ], bedtime: 1155)
  end

  it "changes only your own alerts" do
    other = create(:user)
    patch alerts_settings_path, params: { user: { notify_partner_night: true, email: "x@example.com" } }
    expect(user.reload.notify_partner_night).to be(true)
    expect(user.email).not_to eq("x@example.com")
    expect(other.reload.notify_partner_night).to be(false)
  end

  it "turns a sick day on and off" do
    post sick_settings_path
    expect(Baby.current).to be_sick
    get root_path
    expect(response.body).to include("Sick day")
    post sick_settings_path
    expect(Baby.current).not_to be_sick
  end

  it "picks today's naps, and takes it back" do
    post naps_settings_path, params: { naps: 2 }
    expect(Baby.current.chosen_naps_on(Date.current)).to eq(2)
    post naps_settings_path, params: { naps: 2 }
    expect(Baby.current.chosen_naps_on(Date.current)).to be_nil
  end

  it "lists your devices" do
    create(:push_subscription, user:, device_label: "Chrome on Android")
    get settings_path
    expect(response.body).to include("Chrome on Android")
  end
end
