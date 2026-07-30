require "test_helper"

class TickTickSyncTest < ActiveSupport::TestCase
  class FakeClient
    def initialize(tasks: [], failure: nil)
      @tasks = tasks
      @failure = failure
    end

    def today
      return FetchResult.failure(@failure) if @failure

      FetchResult.success(@tasks)
    end
  end

  def setup
    @user = User.create!(email: "owner@example.com", password: "password123")
    @bowl = Bowl.create!(name: "TickTick Today", user: @user, source: "ticktick_today")
  end

  def api_task(external_id:, title:, project: "Work", priority: 0, due_at: Time.current, all_day: false)
    TickTickApiTask.new(external_id:, title:, project:, priority:, due_at:, all_day:)
  end

  test "creates a scrap and tick_tick_task for a new fetched task" do
    TickTickSync.new(bowl: @bowl, client: FakeClient.new(tasks: [ api_task(external_id: "t1", title: "Write PR description", project: "Bowls", priority: 5) ])).call

    scrap = @bowl.scraps.sole
    assert_equal "Write PR description", scrap.description
    assert_equal "Bowls", scrap.tick_tick_task.project
    assert_equal 5, scrap.tick_tick_task.priority
    assert_equal "t1", scrap.tick_tick_task.external_id
  end

  test "updates the existing scrap and tick_tick_task when a fetched task's title changes" do
    TickTickSync.new(bowl: @bowl, client: FakeClient.new(tasks: [ api_task(external_id: "t1", title: "Old title") ])).call

    TickTickSync.new(bowl: @bowl, client: FakeClient.new(tasks: [ api_task(external_id: "t1", title: "New title", priority: 3) ])).call

    assert_equal 1, @bowl.scraps.count
    scrap = @bowl.scraps.sole
    assert_equal "New title", scrap.description
    assert_equal 3, scrap.tick_tick_task.priority
  end

  test "prunes a scrap whose task is no longer in the fetch result" do
    TickTickSync.new(bowl: @bowl, client: FakeClient.new(tasks: [ api_task(external_id: "t1", title: "Gone tomorrow") ])).call
    assert_equal 1, @bowl.scraps.count

    TickTickSync.new(bowl: @bowl, client: FakeClient.new(tasks: [])).call

    assert_equal 0, @bowl.scraps.count
    assert_equal 0, TickTickTask.count
  end

  test "rolls back the whole batch when a later task's title collides with an existing scrap" do
    Scrap.create!(description: "Collides", user: @user)

    assert_raises(ActiveRecord::RecordInvalid) do
      TickTickSync.new(bowl: @bowl, client: FakeClient.new(tasks: [
        api_task(external_id: "t1", title: "Syncs fine"),
        api_task(external_id: "t2", title: "Collides")
      ])).call
    end

    assert_equal 0, @bowl.reload.scraps.count
    assert_equal 0, TickTickTask.count
  end

  test "leaves existing scraps untouched when the fetch fails" do
    TickTickSync.new(bowl: @bowl, client: FakeClient.new(tasks: [ api_task(external_id: "t1", title: "Stays put") ])).call

    result = TickTickSync.new(bowl: @bowl, client: FakeClient.new(failure: "network error")).call

    assert_not result.ok?
    assert_equal [ "Stays put" ], @bowl.scraps.pluck(:description)
  end
end
