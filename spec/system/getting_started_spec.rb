require "rails_helper"

RSpec.describe "Getting started" do
  it "lets a new user sign up and make their first bowl" do
    visit root_path
    click_on "login"
    click_on "Sign up"
    fill_in "Email", with: "chichi@example.com"
    fill_in "Password", with: "treats"
    fill_in "Password confirmation", with: "treats"
    click_on "Sign up"

    click_on "new_bowl"
    fill_in "Name", with: "Chill"
    click_on "Create Bowl"

    expect(page).to have_css("h2.bowl-name", exact_text: "Chill")
  end
end
