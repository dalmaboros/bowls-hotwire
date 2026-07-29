require "test_helper"

class TickTickTaskTest < ActiveSupport::TestCase
  def setup
    @user = User.create!(email: "owner@example.com", password: "password123")
    @scrap = Scrap.create!(description: "Write PR description", user: @user)
  end

  test "requires an external_id" do
    tick_tick_task = TickTickTask.new(scrap: @scrap)

    assert_not tick_tick_task.valid?
    assert_includes tick_tick_task.errors[:external_id], "can't be blank"
  end

  test "requires external_id to be unique" do
    TickTickTask.create!(scrap: @scrap, external_id: "abc123")

    duplicate_task = TickTickTask.new(scrap: Scrap.create!(description: "Other task", user: @user), external_id: "abc123")

    assert_not duplicate_task.valid?
    assert_includes duplicate_task.errors[:external_id], "has already been taken"
  end

  test "belongs to a scrap" do
    tick_tick_task = TickTickTask.create!(scrap: @scrap, external_id: "abc123")

    assert_equal @scrap, tick_tick_task.scrap
  end
end
