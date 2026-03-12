class AddEnrichmentFksToPushEvents < ActiveRecord::Migration[7.1]
  def change
    add_column :push_events, :actor_id,      :bigint
    add_column :push_events, :repository_id, :bigint

    add_foreign_key :push_events, :actors,       column: :actor_id,      on_delete: :nullify
    add_foreign_key :push_events, :repositories, column: :repository_id, on_delete: :nullify

    add_index :push_events, :actor_id
    add_index :push_events, :repository_id
  end
end