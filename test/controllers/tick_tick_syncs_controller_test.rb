require "test_helper"

class TickTickSyncsControllerTest < ActionDispatch::IntegrationTest
  BASE = "https://api.ticktick.com/open/v1"

  def setup
    @user = User.create!(email: "owner@example.com", password: "password123")
    @bowl = Bowl.create!(name: "TickTick Today", user: @user, source: "ticktick_today")
    sign_in @user
  end

  def teardown
    ENV.delete("TICKTICK_ACCESS_TOKEN")
    super
  end

  test "syncing populates the bowl's scraps and redirects to it" do
    ENV["TICKTICK_ACCESS_TOKEN"] = "tok"
    stub_request(:get, "#{BASE}/project")
      .to_return(body: [ { "id" => "p1", "name" => "Work" } ].to_json, headers: { "Content-Type" => "application/json" })
    stub_request(:get, "#{BASE}/project/p1/data")
      .to_return(
        body: { "tasks" => [ { "id" => "t1", "title" => "Write PR description", "priority" => 5, "status" => 0, "allDay" => false, "dueDate" => Time.current.iso8601 } ] }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    post bowl_tick_tick_sync_path(@bowl)

    assert_redirected_to bowl_path(@bowl)
    assert_equal [ "Write PR description" ], @bowl.reload.scraps.pluck(:description)
  end

  test "a failed sync flashes an error and leaves the bowl unchanged" do
    post bowl_tick_tick_sync_path(@bowl)

    assert_redirected_to bowl_path(@bowl)
    assert_match "Couldn't sync from TickTick", flash[:alert]
    assert_empty @bowl.reload.scraps
  end

  test "a fetched task colliding with an existing scrap title flashes an error instead of crashing" do
    ENV["TICKTICK_ACCESS_TOKEN"] = "tok"
    existing_scrap = Scrap.create!(description: "Write PR description", user: @user)
    @bowl.bowl_scraps.create!(scrap: existing_scrap)

    stub_request(:get, "#{BASE}/project")
      .to_return(body: [ { "id" => "p1", "name" => "Work" } ].to_json, headers: { "Content-Type" => "application/json" })
    stub_request(:get, "#{BASE}/project/p1/data")
      .to_return(
        body: { "tasks" => [ { "id" => "t1", "title" => "Write PR description", "priority" => 5, "status" => 0, "allDay" => false, "dueDate" => Time.current.iso8601 } ] }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    post bowl_tick_tick_sync_path(@bowl)

    assert_redirected_to bowl_path(@bowl)
    assert_match "Couldn't sync from TickTick", flash[:alert]
    assert_equal [ "Write PR description" ], @bowl.reload.scraps.pluck(:description)
  end

  test "cannot sync another user's bowl" do
    other_bowl = Bowl.create!(name: "Someone Else's", user: User.create!(email: "other@example.com", password: "password123"), source: "ticktick_today")

    post bowl_tick_tick_sync_path(other_bowl)

    assert_redirected_to bowls_path
  end

  test "cannot sync a bowl that isn't the TickTick bowl" do
    manual_bowl = Bowl.create!(name: "Weekend Ideas", user: @user)

    post bowl_tick_tick_sync_path(manual_bowl)

    assert_redirected_to bowls_path
  end
end
