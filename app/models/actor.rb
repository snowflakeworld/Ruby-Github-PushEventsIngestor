class Actor < ApplicationRecord
  has_many :push_events

  validates :github_id, presence: true, uniqueness: true
  validates :login,     presence: true

  # Upsert from GitHub user API response
  def self.upsert_from_github!(data)
    find_or_initialize_by(github_id: data["id"]).tap do |actor|
      actor.assign_attributes(
        login:        data["login"],
        display_name: data["name"],
        avatar_url:   data["avatar_url"],
        html_url:     data["html_url"],
        actor_type:   data["type"],
        company:      data["company"],
        location:     data["location"],
        public_repos: data["public_repos"],
        followers:    data["followers"],
        raw_payload:  data,
        fetched_at:   Time.current
      )
      actor.save!
    end
  end

  # Avoid re-fetching if recently refreshed (within 1 hour)
  def stale?
    fetched_at.nil? || fetched_at < 1.hour.ago
  end
end