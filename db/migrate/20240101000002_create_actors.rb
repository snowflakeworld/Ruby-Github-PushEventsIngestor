class CreateActors < ActiveRecord::Migration[7.1]
  def change
    create_table :actors do |t|
      t.bigint  :github_id,   null: false
      t.string  :login,       null: false
      t.string  :display_name
      t.string  :avatar_url
      t.string  :html_url
      t.string  :actor_type   # "User", "Organization", etc.
      t.string  :company
      t.string  :location
      t.integer :public_repos
      t.integer :followers

      # Raw enrichment payload
      t.jsonb   :raw_payload, default: {}

      t.datetime :fetched_at
      t.timestamps
    end

    add_index :actors, :github_id, unique: true
    add_index :actors, :login
  end
end