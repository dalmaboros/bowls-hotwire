require "test_helper"

class BowlTest < ActiveSupport::TestCase
  def setup
    @user = User.create!(email: "owner@example.com", password: "password123")
  end

  test "source defaults to manual" do
    bowl = Bowl.create!(name: "Weekend Ideas", user: @user)

    assert_equal "manual", bowl.source
  end

  test "rejects a source outside the allowed list" do
    bowl = Bowl.new(name: "Weekend Ideas", user: @user, source: "not_a_real_source")

    assert_not bowl.valid?
    assert_includes bowl.errors[:source], "is not included in the list"
  end
end
