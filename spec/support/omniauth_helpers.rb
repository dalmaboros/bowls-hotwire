module OmniAuthHelpers
  def google_auth_hash(**overrides)
    OmniAuth::AuthHash.new(
      { provider: "google_oauth2", uid: "123", info: { email: "chichi@example.com" } }.deep_merge(overrides)
    )
  end

  def stub_google_auth(**overrides)
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth_hash(**overrides)
  end
end

RSpec.configure do |config|
  config.include OmniAuthHelpers

  config.before do
    OmniAuth.config.test_mode = true
  end

  config.after do
    OmniAuth.config.test_mode = false
    OmniAuth.config.mock_auth.delete(:google_oauth2)
  end
end
