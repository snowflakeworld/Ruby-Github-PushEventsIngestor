class EnrichEventWorker
  include Sidekiq::Worker

  sidekiq_options(
    queue:   :enrichment,
    retry:   5,
    backtrace: true
  )

  sidekiq_retry_in do |count, exception|
    case exception
    when GithubClient::RateLimitError
      [120 * (count + 1), 3600].min
    else
      30 * (2 ** count)
    end
  end

  def perform(push_event_id)
    push_event = PushEvent.find_by(id: push_event_id)

    unless push_event
      logger.warn("[EnrichEventWorker] PushEvent #{push_event_id} not found — skipping")
      return
    end

    if push_event.enrichment_status == "enriched"
      logger.info("[EnrichEventWorker] Event #{push_event_id} already enriched — skipping")
      return
    end

    logger.info("[EnrichEventWorker] Enriching PushEvent #{push_event_id} (#{push_event.github_event_id})")
    EventEnricher.new.enrich(push_event)
  rescue ActiveRecord::RecordNotFound
    logger.warn("[EnrichEventWorker] PushEvent #{push_event_id} disappeared — skipping")
  rescue => e
    logger.error("[EnrichEventWorker] Error enriching #{push_event_id}: #{e.class} — #{e.message}")
    raise
  end
end
