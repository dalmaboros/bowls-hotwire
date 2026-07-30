class CreateTickTickTasks < ActiveRecord::Migration[8.0]
  def change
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
  end
end
