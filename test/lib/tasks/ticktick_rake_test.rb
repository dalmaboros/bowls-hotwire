require "test_helper"
require "rake"

class TicktickRakeTest < ActiveSupport::TestCase
  setup do
    Rails.application.load_tasks unless Rake::Task.task_defined?("ticktick:seed_bowl")
    Rake::Task["ticktick:seed_bowl"].reenable
    @user = User.create!(email: "owner@example.com", password: "password123")
    ENV["BOWLS_OWNER_EMAIL"] = @user.email
  end

  def teardown
    ENV.delete("BOWLS_OWNER_EMAIL")
    super
  end

  test "creates the TickTick Today bowl for the given owner" do
    assert_difference("Bowl.count", 1) { Rake::Task["ticktick:seed_bowl"].invoke }

    bowl = Bowl.find_by(user: @user, source: "ticktick_today")
    assert_equal "TickTick Today", bowl.name
  end

  test "is idempotent" do
    Rake::Task["ticktick:seed_bowl"].invoke
    Rake::Task["ticktick:seed_bowl"].reenable

    assert_no_difference("Bowl.count") { Rake::Task["ticktick:seed_bowl"].invoke }
  end
end
