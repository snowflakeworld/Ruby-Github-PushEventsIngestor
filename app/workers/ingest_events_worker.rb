class IngestEventsWorker
  include Sidekiq::Worker

  sidekiq_options(
    queue:   :critical,
    retry:   3,
    backtrace: true
  )

  sidekiq_retry_in do |count, exception|
    case exception
    when GithubClient::RateLimitError
      # Back off significantly on rate limit
      [60 * (count + 1), 3600].min
    else
      # Exponential backoff: 30s, 60s, 120s
      30 * (2 ** count)
    end
  end

  def perform
    logger.info("[IngestEventsWorker] Job started jid=#{jid}")
    result = EventIngestor.new.run
    logger.info("[IngestEventsWorker] Job complete: #{result.inspect}")
  rescue => e
    logger.error("[IngestEventsWorker] Job failed: #{e.class} — #{e.message}")
    raise  # Let Sidekiq handle retry
  end
end
