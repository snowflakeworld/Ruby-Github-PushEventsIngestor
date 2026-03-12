namespace :ingest do
  desc "Run a single ingestion pass from GitHub Public Events API"
  task run: :environment do
    logger = Rails.logger
    logger.info("[ingest:run] Starting one-shot ingestion")

    begin
      result = EventIngestor.new.run
      logger.info("[ingest:run] Complete: #{result.inspect}")
      puts "✅ Ingestion complete: #{result.inspect}"
    rescue => e
      logger.error("[ingest:run] Fatal error: #{e.class} — #{e.message}")
      puts "❌ Ingestion failed: #{e.message}"
      exit 1
    end
  end

  desc "Run continuous ingestion (polls every 60s, respects rate limits)"
  task schedule: :environment do
    logger = Rails.logger
    poll_interval = ENV.fetch("POLL_INTERVAL_SECONDS", "60").to_i

    logger.info("[ingest:schedule] Starting continuous ingestion loop (interval=#{poll_interval}s)")
    puts "🔄 Continuous ingestion started. Polling every #{poll_interval}s. Ctrl+C to stop."

    trap("INT")  { puts "\n⏹  Stopping ingestion..."; exit 0 }
    trap("TERM") { puts "\n⏹  Stopping ingestion..."; exit 0 }

    loop do
      begin
        result = EventIngestor.new.run
        logger.info("[ingest:schedule] Poll complete: #{result.inspect}")
      rescue GithubClient::RateLimitError => e
        logger.warn("[ingest:schedule] Rate limited — sleeping 60s extra: #{e.message}")
        sleep(60)
      rescue => e
        logger.error("[ingest:schedule] Error in poll loop: #{e.class} — #{e.message}")
        # Don't crash the loop on transient errors
      end

      logger.info("[ingest:schedule] Sleeping #{poll_interval}s until next poll")
      sleep(poll_interval)
    end
  end

  desc "Show ingestion stats"
  task stats: :environment do
    total     = PushEvent.count
    enriched  = PushEvent.enriched.count
    pending   = PushEvent.pending_enrichment.count
    failed    = PushEvent.failed_enrichment.count
    actors    = Actor.count
    repos     = Repository.count

    puts <<~STATS
      📊 Ingestion Stats
      ─────────────────────────────
      Push Events:   #{total}
        ✅ Enriched:  #{enriched}
        ⏳ Pending:   #{pending}
        ❌ Failed:    #{failed}
      Actors:        #{actors}
      Repositories:  #{repos}
      ─────────────────────────────
    STATS
  end
end