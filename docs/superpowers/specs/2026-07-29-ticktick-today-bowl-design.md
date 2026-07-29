# TickTick Today Bowl Design

## Goal

A "TickTick Today" bowl that behaves like any other Bowl — pull a random scrap on the show page — except its scraps are synced from TickTick tasks due today instead of typed in by hand. First step toward presenting tasks generally in a "bowls" format.

## Motivation

The idea-bowl metaphor (reach in, pull a scrap, do the activity) fits task selection as well as it fits hobby ideas. Dayboard already proved the "pull a random due-today task" interaction with its Task Jar, but that's cache-only and never persists task metadata. This brings the same TickTick data into Bowls' existing domain model, with project/priority/due date persisted for later use even though the UI won't surface them yet.

## Scope

Single-tenant: one hardcoded TickTick account (yours), matching dayboard's `TICKTICK_ACCESS_TOKEN` ENV var approach. Bowls' multi-user accounts are unaffected — only your seeded bowl has a TickTick source.

Non-goal: pulling a scrap does not mark the TickTick task complete or remove it. Read-only sync in both directions except for the prune-on-no-longer-due behavior described below.

Known limitation: `Scrap#description` validates uniqueness scoped to `user_id`. Two TickTick tasks due the same day with identical titles will collide on upsert (the second `Scrap.create!` raises). Accepted for v1 — same-day identical task titles are rare enough not to design around yet; revisit if it actually happens.

## Data Model

### `bowls` — add `source` column

```ruby
add_column :bowls, :source, :string, null: false, default: "manual"
```

`"manual"` (default) for every existing/ordinary bowl. `"ticktick_today"` for the one seeded bowl this feature creates.

### `tick_tick_tasks` — new table

```ruby
create_table :tick_tick_tasks do |t|
  t.references :scrap, null: false, foreign_key: true
  t.string :external_id, null: false
  t.string :project
  t.integer :priority
  t.datetime :due_at
  t.boolean :all_day
  t.timestamps
end
add_index :tick_tick_tasks, :external_id, unique: true
```

```ruby
class TickTickTask < ApplicationRecord
  belongs_to :scrap
  validates :external_id, presence: true, uniqueness: true
end
```

```ruby
class Scrap < ActiveRecord::Base
  has_one :tick_tick_task, dependent: :destroy
  has_many :bowl_scraps, dependent: :destroy
  # existing associations/validations unchanged otherwise
end
```

`dependent: :destroy` on both is required, not incidental: the prune step below destroys a `Scrap` directly, and `bowl_scraps.scrap_id` carries a DB foreign-key constraint — without the cascade, that destroy raises instead of cleaning up.

```ruby
class Bowl < ActiveRecord::Base
  has_many :tick_tick_tasks, through: :scraps
  # existing associations/validations unchanged otherwise
end
```

A synced task is a real `Scrap` (`description` = task title) attached to the bowl through the existing `bowl_scraps` join. `BowlsController#show`'s `@scraps.sample` needs no changes — `TickTickTask` just rides along on the `Scrap` it created, holding metadata (project, priority, due date, external id) that isn't displayed yet.

## Sync Flow

### `TickTickClient`

Ported from `dayboard/app/clients/tick_tick_client.rb`: `#today` calls `/project`, then `/project/:id/data` for each, filters to due-today and not-completed, returns a `FetchResult` (success/failure). Same `TICKTICK_ACCESS_TOKEN` ENV var — set to the same token used in dayboard, or a fresh one via the same OAuth exchange dayboard already has.

One real change from the ported version: dayboard's `#to_task` builds a plain `TickTickTask` object — a name we need for the new *persisted* model instead. The ported client returns a `TickTickApiTask` value object (same shape, renamed to avoid colliding with the AR model below), with an `external_id` reader added (from TickTick's `task["id"]`) since the sync needs it for idempotent upserts, which dayboard's read-only cache never required.

### `TickTickSync` service

`app/services/tick_tick_sync.rb` — a workflow spanning `Bowl`, `Scrap`, and `TickTickTask`, so it lives outside any one model.

```ruby
class TickTickSync
  def initialize(bowl:)
    @bowl = bowl
  end

  def call
    result = TickTickClient.new.today
    return result unless result.ok?

    sync_tasks(result.data)
    result
  end

  private

  def sync_tasks(tasks)
    tasks.each { |task| upsert(task) }
    prune(tasks.map(&:external_id))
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
```

`TickTickApiTask` exposes `external_id`/`title`/`priority`/`all_day`/`due_at`/`project` readers — the same fields as dayboard's `TickTickTask`, plus `external_id`.

### Trigger

```ruby
# config/routes.rb
resources :bowls do
  resource :tick_tick_sync, only: :create
end
```

```ruby
class TickTickSyncsController < ApplicationController
  before_action :authenticate_user!

  def create
    bowl = current_user.bowls.find(params[:bowl_id])
    result = TickTickSync.new(bowl:).call

    flash[:alert] = "Couldn't sync from TickTick: #{result.error}" unless result.ok?
    redirect_to bowl
  end
end
```

On failure, existing scraps are left untouched — no partial/destructive update.

## UI

### Seeding

A one-off rake task creates the singleton bowl:

```ruby
# lib/tasks/ticktick.rake
namespace :ticktick do
  desc "Seed the TickTick Today bowl"
  task seed_bowl: :environment do
    Bowl.find_or_create_by!(user: User.find_by!(email: ENV.fetch("BOWLS_OWNER_EMAIL")), source: "ticktick_today") do |bowl|
      bowl.name = "TickTick Today"
    end
  end
end
```

Run once; from then on it shows up in the bowls index like any other bowl.

### Show page

`BowlPresenter` (new — no presenter exists for `Bowl` yet) exposes whether to show the refresh control:

```ruby
class BowlPresenter
  def initialize(bowl)
    @bowl = bowl
  end

  def synced_from_ticktick?
    @bowl.source == "ticktick_today"
  end
end
```

`show.html.erb` branches only on presenter output (per the no-logic-in-views rule):

```erb
<% if @bowl_presenter.synced_from_ticktick? %>
  <%= button_to "Refresh from TickTick", bowl_tick_tick_sync_path(@bowl), method: :post %>
<% end %>
```

Naming flagged for pushback at build time: `synced_from_ticktick?` vs `ticktick_sourced?` vs `pulls_from_ticktick?` — worth a second look against the naming philosophy before committing.

## Testing

- `spec/models/tick_tick_task_spec.rb` — shoulda associations (`belongs_to :scrap`), validations.
- `spec/services/tick_tick_sync_spec.rb` — new task creates Scrap + TickTickTask + bowl_scrap; existing task with changed title/project/priority updates in place (same external_id); task no longer in fetch result gets pruned (scrap, bowl_scrap, and tick_tick_task all gone); API failure leaves bowl's scraps untouched.
- `spec/requests/tick_tick_syncs_spec.rb` — POST success redirects with fresh scraps; POST failure redirects with flash, no data change.
- `spec/clients/tick_tick_client_spec.rb` — ported from dayboard's, adjusted for `TickTickApiTask` and the added `external_id`.
- `spec/presenters/bowl_presenter_spec.rb` — `#synced_from_ticktick?` true/false.
