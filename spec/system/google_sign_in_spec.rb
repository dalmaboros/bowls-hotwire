require "rails_helper"

RSpec.describe "Signing in with Google" do
  before { stub_google_auth }

  it "signs in from the home page" do
    visit root_path
    click_on "login w/google"

    expect(page).to have_link("new_bowl", href: new_bowl_path)
  end

  it "signs in from the log-in page" do
    visit new_user_session_path
    click_on "Sign in with Google"

    expect(page).to have_link("new_bowl", href: new_bowl_path)
  end
end
