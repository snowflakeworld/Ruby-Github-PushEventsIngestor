# EventIngestor fetches GitHub public events, filters for PushEvents,
# persists them idempotently, and enqueues enrichment jobs.
class EventIngestor
  def initialize(client: GithubClient.new, logger: Rails.logger)
    @client = client
    @logger = logger
  end

  def run
    @logger.info("[EventIngestor] Starting ingestion run")

    events = fetch_events
    return if events.nil? || events.empty?

    push_events = filter_push_events(events)
    @logger.info("[EventIngestor] Found #{push_events.size} PushEvents out of #{events.size} total events")

    results = { ingested: 0, skipped: 0, errors: 0 }

    push_events.each do |event|
      process_event(event, results)
    end

    @logger.info(
      "[EventIngestor] Run complete — " \
      "ingested=#{results[:ingested]} skipped=#{results[:skipped]} errors=#{results[:errors]}"
    )

    results
  rescue GithubClient::RateLimitError => e
    @logger.warn("[EventIngestor] Rate limited — skipping this run. #{e.message}")
    { ingested: 0, skipped: 0, errors: 0, rate_limited: true }
  rescue GithubClient::NotModifiedError => e
    @logger.info("[EventIngestor] No new events since last poll (304 Not Modified)")
    { ingested: 0, skipped: 0, errors: 0, not_modified: true }
  rescue => e
    @logger.error("[EventIngestor] Unexpected error: #{e.class} — #{e.message}")
    @logger.error(e.backtrace.first(5).join("\n"))
    raise
  end

  private

  def fetch_events
    @client.public_events
  rescue GithubClient::NotModifiedError => e
    raise
  end

  def filter_push_events(events)
    events.select { |e| e["type"] == "PushEvent" }
  end

  def process_event(event, results)
    github_event_id = event["id"]

    # Idempotency: skip if already persisted
    if PushEvent.exists?(github_event_id: github_event_id)
      @logger.debug("[EventIngestor] Skipping duplicate event #{github_event_id}")
      results[:skipped] += 1
      return
    end

    push_event = PushEvent.build_from_github(event)

    if push_event.save
      @logger.info(
        "[EventIngestor] Persisted event #{github_event_id} " \
        "repo=#{push_event.repository_identifier} " \
        "actor=#{push_event.actor_login} " \
        "ref=#{push_event.ref}"
      )
      results[:ingested] += 1

      # Enqueue enrichment (Extension A: non-blocking, background)
      EnrichEventWorker.perform_async(push_event.id)
    else
      @logger.error(
        "[EventIngestor] Failed to save event #{github_event_id}: #{push_event.errors.full_messages}"
      )
      results[:errors] += 1
    end
  rescue => e
    @logger.error("[EventIngestor] Error processing event #{event['id']}: #{e.message}")
    results[:errors] += 1
  end
end
