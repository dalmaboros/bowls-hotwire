class TickTickApiTask
  attr_reader :external_id, :title, :priority, :all_day, :due_at, :project

  def initialize(external_id:, title:, priority:, all_day:, due_at:, project: nil)
    @external_id = external_id
    @title = title
    @priority = priority
    @all_day = all_day
    @due_at = due_at
    @project = project
  end
end
