class CreateRepositories < ActiveRecord::Migration[7.1]
  def change
    create_table :repositories do |t|
      t.bigint  :github_id,   null: false
      t.string  :full_name,   null: false   # "owner/repo"
      t.string  :name
      t.string  :html_url
      t.text    :description
      t.string  :language
      t.boolean :private,     default: false
      t.boolean :fork,        default: false
      t.integer :stargazers_count
      t.integer :forks_count
      t.integer :open_issues_count
      t.string  :default_branch

      # Raw enrichment payload
      t.jsonb   :raw_payload, default: {}

      t.datetime :fetched_at
      t.timestamps
    end

    add_index :repositories, :github_id, unique: true
    add_index :repositories, :full_name
  end
end