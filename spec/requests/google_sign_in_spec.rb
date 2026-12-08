require "rails_helper"

RSpec.describe "Google sign-in" do
  before do
    stub_google_auth
    Rails.application.env_config["omniauth.auth"] = google_auth_hash
  end

  after { Rails.application.env_config.delete("omniauth.auth") }

  it "signs the user in and takes them to their bowls" do
    get user_google_oauth2_omniauth_callback_path
    follow_redirect!
    expect(response.body).to have_link("new_bowl", href: new_bowl_path)
  end
end
