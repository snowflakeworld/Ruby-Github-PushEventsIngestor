require "sidekiq"
require "sidekiq-cron"

Sidekiq.configure_server do |config|
  config.redis = { url: ENV.fetch("REDIS_URL", "redis://localhost:6379/0") }

  config.on(:startup) do
    # Poll GitHub every 60 seconds (respects unauthenticated rate limit: 60 req/hr)
    Sidekiq::Cron::Job.load_from_hash({
      "ingest_github_events" => {
        "cron"  => "*/60 * * * * *",   # every 60 seconds
        "class" => "IngestEventsWorker"
      }
    })
  end
end

Sidekiq.configure_client do |config|
  config.redis = { url: ENV.fetch("REDIS_URL", "redis://localhost:6379/0") }
end