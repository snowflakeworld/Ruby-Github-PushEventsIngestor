class Repository < ApplicationRecord
  has_many :push_events

  validates :github_id, presence: true, uniqueness: true
  validates :full_name, presence: true

  # Upsert from GitHub repo API response
  def self.upsert_from_github!(data)
    find_or_initialize_by(github_id: data["id"]).tap do |repo|
      repo.assign_attributes(
        full_name:         data["full_name"],
        name:              data["name"],
        html_url:          data["html_url"],
        description:       data["description"],
        language:          data["language"],
        private:           data["private"],
        fork:              data["fork"],
        stargazers_count:  data["stargazers_count"],
        forks_count:       data["forks_count"],
        open_issues_count: data["open_issues_count"],
        default_branch:    data["default_branch"],
        raw_payload:       data,
        fetched_at:        Time.current
      )
      repo.save!
    end
  end

  def stale?
    fetched_at.nil? || fetched_at < 1.hour.ago
  end
end