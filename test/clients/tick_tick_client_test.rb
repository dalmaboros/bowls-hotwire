require "test_helper"

class TickTickClientTest < ActiveSupport::TestCase
  BASE = "https://api.ticktick.com/open/v1"

  def setup
    ENV.delete("TICKTICK_ACCESS_TOKEN")
  end

  def teardown
    ENV.delete("TICKTICK_ACCESS_TOKEN")
    super
  end

  test "returns only today's incomplete tasks" do
    ENV["TICKTICK_ACCESS_TOKEN"] = "tok"
    due_today = Time.current.iso8601

    stub_request(:get, "#{BASE}/project")
      .to_return(body: [ { "id" => "p1", "name" => "Work" } ].to_json, headers: { "Content-Type" => "application/json" })

    stub_request(:get, "#{BASE}/project/p1/data")
      .to_return(
        body: {
          "tasks" => [
            { "id" => "t1", "title" => "Due today", "priority" => 5, "status" => 0, "allDay" => false, "dueDate" => due_today },
            { "id" => "t2", "title" => "Done", "priority" => 0, "status" => 2, "allDay" => false, "dueDate" => due_today },
            { "id" => "t3", "title" => "Next week", "priority" => 0, "status" => 0, "allDay" => false, "dueDate" => 7.days.from_now.iso8601 }
          ]
        }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    result = TickTickClient.new.today

    assert result.ok?
    assert_equal [ "Due today" ], result.data.map(&:title)
    assert_equal "t1", result.data.first.external_id
    assert_equal "Work", result.data.first.project
  end

  test "returns a failure without making a request when the token is missing" do
    result = TickTickClient.new.today

    assert_not result.ok?
    assert_not_requested :get, /ticktick\.com/
  end

  test "returns a failure when the API errors" do
    ENV["TICKTICK_ACCESS_TOKEN"] = "tok"
    stub_request(:get, "#{BASE}/project").to_return(status: 500)

    assert_not TickTickClient.new.today.ok?
  end

  test "treats a task due today in Pacific time as due today, even though the UTC calendar day has already rolled over" do
    travel_to Time.utc(2026, 7, 16, 1, 0, 0) do # 6pm PDT on July 15th, but already July 16th in UTC
      ENV["TICKTICK_ACCESS_TOKEN"] = "tok"
      due_at_pacific_midnight = "2026-07-15T00:00:00-07:00"

      stub_request(:get, "#{BASE}/project")
        .to_return(body: [ { "id" => "p1", "name" => "Work" } ].to_json, headers: { "Content-Type" => "application/json" })
      stub_request(:get, "#{BASE}/project/p1/data")
        .to_return(
          body: { "tasks" => [ { "id" => "t1", "title" => "Still today in Pacific time", "priority" => 0, "status" => 0, "allDay" => true, "dueDate" => due_at_pacific_midnight } ] }.to_json,
          headers: { "Content-Type" => "application/json" }
        )

      result = TickTickClient.new.today

      assert result.ok?
      assert_equal [ "Still today in Pacific time" ], result.data.map(&:title)
    end
  end
end
