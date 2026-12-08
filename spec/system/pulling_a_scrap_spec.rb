require "rails_helper"

RSpec.describe "Pulling a scrap", :js do
  let(:bowl) { create(:bowl, name: "Chill") }

  before do
    sign_in bowl.user
    visit bowl_path(bowl)
    page.execute_script("$.fx.off = true")
  end

  it "adds a scrap to a bowl and pulls it back out" do
    find_by_id("show-scraps-button").click
    expect(page).to have_text("This bowl has no scraps")
    find_by_id("add-scraps-button").click
    fill_in "scrap description", with: "Skateboard"
    click_on "add scrap"
    click_on "pull a scrap"

    expect(page).to have_css("h2.scrap-h2", exact_text: '"Skateboard"')
  end
end
