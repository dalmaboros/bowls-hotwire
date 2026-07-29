require "test_helper"

class ScrapTest < ActiveSupport::TestCase
  def setup
    @user = User.create!(email: "owner@example.com", password: "password123")
    @scrap = Scrap.create!(description: "Write PR description", user: @user)
  end

  test "destroying a scrap destroys its tick_tick_task" do
    TickTickTask.create!(scrap: @scrap, external_id: "abc123")

    assert_difference("TickTickTask.count", -1) { @scrap.destroy }
  end

  test "destroying a scrap destroys its bowl_scraps" do
    bowl = Bowl.create!(name: "Weekend Ideas", user: @user)
    bowl.bowl_scraps.create!(scrap: @scrap)

    assert_difference("BowlScrap.count", -1) { @scrap.destroy }
  end
end
