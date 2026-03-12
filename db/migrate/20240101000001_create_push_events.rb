class CreatePushEvents < ActiveRecord::Migration[7.1]
  def change
    create_table :push_events do |t|
      # GitHub's own event ID — unique constraint for idempotency
      t.string  :github_event_id,  null: false
      t.string  :event_type,       null: false, default: "PushEvent"

      # Structured queryable fields (Story 2)
      t.string  :repository_identifier   # "owner/repo"
      t.bigint  :push_id                 # payload.push_id
      t.string  :ref                     # payload.ref
      t.string  :head                    # payload.head
      t.string  :before                  # payload.before
      t.integer :commit_count

      # Actor info (denormalized for fast queries)
      t.bigint  :actor_github_id
      t.string  :actor_login

      # Raw payload for audit/debug (Story 2)
      t.jsonb   :raw_payload,  null: false, default: {}

      # Enrichment status
      t.string  :enrichment_status, null: false, default: "pending"
      t.datetime :enriched_at

      # Rate-limit / retry metadata
      t.integer :enrichment_attempts, null: false, default: 0
      t.string  :enrichment_error

      t.timestamps
    end

    add_index :push_events, :github_event_id, unique: true
    add_index :push_events, :repository_identifier
    add_index :push_events, :actor_login
    add_index :push_events, :enrichment_status
    add_index :push_events, :created_at
    add_index :push_events, :raw_payload, using: :gin
  end
end