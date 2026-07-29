require "net/http"
require "json"

class TickTickClient
  BASE_URL = "https://api.ticktick.com/open/v1".freeze
  COMPLETED_STATUS = 2

  def today
    return FetchResult.failure("Missing TICKTICK_ACCESS_TOKEN") if token.blank?

    tasks = projects.flat_map { |project| tasks_for(project) }
    FetchResult.success(tasks.select { |task| due_today?(task) && !completed?(task) }.map { |task| to_task(task) })
  rescue StandardError => e
    FetchResult.failure(e.message)
  end

  private

  def token
    ENV["TICKTICK_ACCESS_TOKEN"]
  end

  def projects
    get("/project")
  end

  def tasks_for(project)
    get("/project/#{project.fetch("id")}/data")
      .fetch("tasks", [])
      .map { |task| task.merge("projectName" => project["name"]) }
  end

  def get(path)
    uri = URI("#{BASE_URL}#{path}")
    request = Net::HTTP::Get.new(uri)
    request["Authorization"] = "Bearer #{token}"
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 5, read_timeout: 8) do |http|
      http.request(request)
    end
    raise "TickTick API returned #{response.code}" unless response.code.to_i == 200

    JSON.parse(response.body)
  end

  def completed?(task)
    task["status"].to_i == COMPLETED_STATUS
  end

  def due_today?(task)
    raw = task["dueDate"]
    return false if raw.blank?

    Time.zone.parse(raw).to_date == Date.current
  end

  def to_task(task)
    TickTickApiTask.new(
      external_id: task["id"],
      title: task["title"],
      priority: task["priority"].to_i,
      all_day: task["allDay"] == true,
      due_at: Time.zone.parse(task["dueDate"]),
      project: task["projectName"]
    )
  end
end
