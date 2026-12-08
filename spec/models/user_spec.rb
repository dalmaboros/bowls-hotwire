require "rails_helper"

RSpec.describe User do
  describe "associations" do
    it { is_expected.to have_many(:bowls) }
    it { is_expected.to have_many(:scraps) }
  end

  describe ".from_omniauth" do
    let(:google_auth) do
      OmniAuth::AuthHash.new(
        provider: "google_oauth2",
        uid: "123",
        info: { email: "chichi@example.com", first_name: "Chi Chi", last_name: "Cat" }
      )
    end

    context "when a user with that email exists" do
      let!(:existing_user) { create(:user, email: "chichi@example.com") }

      it "returns that user" do
        expect(described_class.from_omniauth(google_auth)).to eq(existing_user)
      end
    end

    context "when no user has that email" do
      it "creates a user from the Google profile" do
        expect(described_class.from_omniauth(google_auth)).to have_attributes(
          persisted?: true,
          email: "chichi@example.com",
          first_name: "Chi Chi",
          provider: "google_oauth2",
          uid: "123"
        )
      end
    end
  end
end
