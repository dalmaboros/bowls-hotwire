class TickTickSync
  def initialize(bowl:, client: TickTickClient.new)
    @bowl = bowl
    @client = client
  end

  def call
    result = @client.today
    return result unless result.ok?

    sync_tasks(result.data)
    result
  end

  private

  def sync_tasks(tasks)
    ActiveRecord::Base.transaction do
      tasks.each { |task| upsert(task) }
      prune(tasks.map(&:external_id))
    end
  end

  def upsert(task)
    tick_tick_task = TickTickTask.find_or_initialize_by(external_id: task.external_id)
    scrap = tick_tick_task.scrap || Scrap.create!(description: task.title, user: @bowl.user)
    scrap.update!(description: task.title)
    tick_tick_task.update!(scrap:, project: task.project, priority: task.priority, due_at: task.due_at, all_day: task.all_day)

    @bowl.bowl_scraps.find_or_create_by!(scrap:)
  end

  def prune(fetched_ids)
    @bowl.tick_tick_tasks.where.not(external_id: fetched_ids).find_each do |stale_task|
      stale_task.scrap.destroy
    end
  end
end
