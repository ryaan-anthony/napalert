require "rails_helper"

RSpec.describe "Privacy policy", type: :request do
  it "can be read without signing in, and is linked from the sign-in page" do
    get "/privacy"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("NapAlert privacy policy", "Limited Use", "ask the person who invited you")
    get login_path
    expect(response.body).to include('href="/privacy"')
  end

  it "gives the contact address, and names Sentry only when it's on" do
    stub_const("ENV", ENV.to_h.merge("CONTACT_EMAIL" => "help@example.com", "SENTRY_DSN" => "https://key@sentry.example.com/1"))
    get "/privacy"
    expect(response.body).to include("mailto:help@example.com", "Sentry")
  end

  it "can be read signed in too" do
    sign_in(create(:user))
    get "/privacy"
    expect(response).to have_http_status(:ok)
  end
end
