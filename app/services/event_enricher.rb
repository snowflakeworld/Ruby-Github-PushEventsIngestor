# EventEnricher fetches actor and repository details for a PushEvent.
# It avoids redundant fetches by:
#   1. Reusing Actor/Repository records that were recently fetched (< 1 hour old)
#   2. Using ETag caching in GithubClient for HTTP-level deduplication
class EventEnricher
  def initialize(client: GithubClient.new, logger: Rails.logger)
    @client = client
    @logger = logger
  end

  def enrich(push_event)
    @logger.info("[EventEnricher] Enriching event #{push_event.github_event_id}")

    actor_record = fetch_or_reuse_actor(push_event)
    repo_record  = fetch_or_reuse_repository(push_event)

    push_event.mark_enriched!(actor_record, repo_record)

    @logger.info(
      "[EventEnricher] Enriched event #{push_event.github_event_id} " \
      "actor=#{actor_record&.login} repo=#{repo_record&.full_name}"
    )

    true
  rescue GithubClient::RateLimitError => e
    @logger.warn("[EventEnricher] Rate limited while enriching #{push_event.github_event_id}: #{e.message}")
    push_event.mark_enrichment_failed!("rate_limited: #{e.message}")
    false
  rescue => e
    @logger.error(
      "[EventEnricher] Failed to enrich event #{push_event.github_event_id}: " \
      "#{e.class} — #{e.message}"
    )
    push_event.mark_enrichment_failed!(e.message)
    false
  end

  private

  # Reuse existing Actor if it was fetched recently; otherwise fetch from GitHub
  def fetch_or_reuse_actor(push_event)
    login = push_event.actor_login
    return nil if login.blank?

    existing = Actor.find_by(login: login)
    if existing && !existing.stale?
      @logger.debug("[EventEnricher] Reusing cached actor #{login} (fetched #{existing.fetched_at})")
      return existing
    end

    actor_url = push_event.actor_url
    return nil if actor_url.blank?

    @logger.info("[EventEnricher] Fetching actor data from #{actor_url}")
    data = @client.fetch_url(actor_url)
    return nil if data.nil?

    Actor.upsert_from_github!(data)
  rescue => e
    @logger.warn("[EventEnricher] Could not fetch actor #{login}: #{e.message}")
    nil
  end

  # Reuse existing Repository if recently fetched; otherwise fetch from GitHub
  def fetch_or_reuse_repository(push_event)
    full_name = push_event.repository_identifier
    return nil if full_name.blank?

    existing = Repository.find_by(full_name: full_name)
    if existing && !existing.stale?
      @logger.debug("[EventEnricher] Reusing cached repository #{full_name}")
      return existing
    end

    repo_url = push_event.repo_url
    return nil if repo_url.blank?

    @logger.info("[EventEnricher] Fetching repository data from #{repo_url}")
    data = @client.fetch_url(repo_url)
    return nil if data.nil?

    Repository.upsert_from_github!(data)
  rescue => e
    @logger.warn("[EventEnricher] Could not fetch repository #{full_name}: #{e.message}")
    nil
  end
end
