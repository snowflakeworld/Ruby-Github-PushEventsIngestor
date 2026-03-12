require_relative "boot"
require "rails"
require "active_model/railtie"
require "active_record/railtie"
require "action_controller/railtie"
require "action_view/railtie"
require "rails/test_unit/railtie"

Bundler.require(*Rails.groups)

module GithubIngestor
  class Application < Rails::Application
    config.load_defaults 7.1
    config.api_only = true

    # Structured logging
    config.log_level = ENV.fetch("LOG_LEVEL", "info").to_sym
    config.log_tags = [:request_id]

    # Autoload lib
    config.autoload_lib(ignore: %w[assets tasks])

    # Time zone
    config.time_zone = "UTC"

    # Sidekiq as ActiveJob adapter
    config.active_job.queue_adapter = :sidekiq
  end
end