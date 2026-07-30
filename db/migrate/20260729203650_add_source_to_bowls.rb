class AddSourceToBowls < ActiveRecord::Migration[8.0]
  def change
    add_column :bowls, :source, :string, null: false, default: "manual"
  end
end
