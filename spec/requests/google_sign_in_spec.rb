require "rails_helper"

RSpec.describe "Google sign-in" do
  let(:google_auth) do
    OmniAuth::AuthHash.new(provider: "google_oauth2", uid: "123", info: { email: "chichi@example.com" })
  end

  before do
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth
    Rails.application.env_config["omniauth.auth"] = google_auth
  end

  after do
    OmniAuth.config.test_mode = false
    OmniAuth.config.mock_auth.delete(:google_oauth2)
    Rails.application.env_config.delete("omniauth.auth")
  end

  it "signs the user in and takes them to their bowls" do
    get user_google_oauth2_omniauth_callback_path
    follow_redirect!
    expect(response.body).to have_link("new_bowl", href: new_bowl_path)
  end
end
