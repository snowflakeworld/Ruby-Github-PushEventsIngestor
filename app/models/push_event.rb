# == Schema ==
# github_event_id    :string   (unique, GitHub's event ID)
# push_id            :bigint   (payload.push_id)
# ref                :string
# head               :string
# before             :string
# repository_identifier :string  ("owner/repo")
# actor_login        :string
# actor_github_id    :bigint
# raw_payload        :jsonb
# enrichment_status  :string   (pending | enriched | failed | skipped)
# actor_id           :bigint   (FK -> actors)
# repository_id      :bigint   (FK -> repositories)

class PushEvent < ApplicationRecord
  belongs_to :actor,      optional: true
  belongs_to :repository, optional: true

  ENRICHMENT_STATUSES = %w[pending enriched failed skipped].freeze

  validates :github_event_id, presence: true, uniqueness: true
  validates :raw_payload,     presence: true
  validates :enrichment_status, inclusion: { in: ENRICHMENT_STATUSES }

  scope :pending_enrichment, -> { where(enrichment_status: "pending") }
  scope :enriched,           -> { where(enrichment_status: "enriched") }
  scope :failed_enrichment,  -> { where(enrichment_status: "failed") }
  scope :recent,             -> { order(created_at: :desc) }

  # Build a PushEvent from a raw GitHub API event hash
  def self.build_from_github(event)
    payload = event["payload"] || {}
    repo    = event["repo"]    || {}
    actor   = event["actor"]   || {}

    new(
      github_event_id:       event["id"],
      event_type:            event["type"],
      repository_identifier: repo["name"],
      push_id:               payload["push_id"],
      ref:                   payload["ref"],
      head:                  payload["head"],
      before:                payload["before"],
      commit_count:          payload["size"],
      actor_github_id:       actor["id"],
      actor_login:           actor["login"],
      raw_payload:           event,
      enrichment_status:     "pending"
    )
  end

  def actor_url
    raw_payload.dig("actor", "url")
  end

  def repo_url
    raw_payload.dig("repo", "url")
  end

  def enrichment_pending?
    enrichment_status == "pending"
  end

  def mark_enriched!(actor_record, repo_record)
    update!(
      actor:            actor_record,
      repository:       repo_record,
      enrichment_status: "enriched",
      enriched_at:      Time.current
    )
  end

  def mark_enrichment_failed!(error_message)
    increment!(:enrichment_attempts)
    update!(
      enrichment_status: enrichment_attempts >= 3 ? "failed" : "pending",
      enrichment_error:  error_message
    )
  end
end