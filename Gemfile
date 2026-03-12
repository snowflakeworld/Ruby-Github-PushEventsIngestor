source "https://rubygems.org"
git_source(:github) { |repo| "https://github.com/#{repo}.git" }

ruby "3.3.0"

gem "rails", "~> 7.1.0"
gem "pg", "~> 1.5"
gem "puma", "~> 6.4"

# Background jobs
gem "sidekiq", "~> 7.2"
gem "sidekiq-cron", "~> 1.12"

# HTTP client with retry + rate-limit awareness
gem "faraday", "~> 2.9"
gem "faraday-retry", "~> 2.2"

# Structured logging
gem "lograge", "~> 0.14"

# Environment config
gem "dotenv-rails", groups: [:development, :test]

group :development, :test do
  gem "rspec-rails", "~> 6.1"
  gem "factory_bot_rails", "~> 6.4"
  gem "faker", "~> 3.2"
  gem "webmock", "~> 3.23"
  gem "vcr", "~> 6.2"
  gem "shoulda-matchers", "~> 6.1"
  gem "database_cleaner-active_record", "~> 2.1"
end

group :development do
  gem "rubocop-rails", require: false
end