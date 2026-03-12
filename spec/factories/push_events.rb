FactoryBot.define do
  factory :push_event do
    sequence(:github_event_id) { |n| "event_#{n}" }
    event_type            { "PushEvent" }
    repository_identifier { "octocat/Hello-World" }
    sequence(:push_id)    { |n| 1000 + n }
    ref                   { "refs/heads/main" }
    head                  { SecureRandom.hex(20) }
    before                { SecureRandom.hex(20) }
    commit_count          { 1 }
    actor_login           { "octocat" }
    actor_github_id       { 1 }
    enrichment_status     { "pending" }
    raw_payload do
      {
        "id"    => github_event_id,
        "type"  => "PushEvent",
        "actor" => { "id" => 1, "login" => "octocat", "url" => "https://api.github.com/users/octocat" },
        "repo"  => { "id" => 1296269, "name" => "octocat/Hello-World", "url" => "https://api.github.com/repos/octocat/Hello-World" },
        "payload" => {
          "push_id" => push_id,
          "ref"     => ref,
          "head"    => head,
          "before"  => before,
          "size"    => commit_count
        }
      }
    end

    trait :enriched do
      enrichment_status { "enriched" }
      enriched_at       { Time.current }
    end

    trait :failed do
      enrichment_status { "failed" }
      enrichment_error  { "rate_limited" }
      enrichment_attempts { 3 }
    end
  end

  factory :actor do
    sequence(:github_id) { |n| n }
    sequence(:login)     { |n| "user_#{n}" }
    display_name         { "Test User" }
    avatar_url           { "https://avatars.githubusercontent.com/u/1" }
    html_url             { "https://github.com/octocat" }
    actor_type           { "User" }
    fetched_at           { Time.current }
    raw_payload          { {} }
  end

  factory :repository do
    sequence(:github_id) { |n| n }
    sequence(:full_name) { |n| "owner/repo-#{n}" }
    name                 { full_name.split("/").last }
    html_url             { "https://github.com/#{full_name}" }
    language             { "Ruby" }
    private              { false }
    fork                 { false }
    stargazers_count     { 42 }
    fetched_at           { Time.current }
    raw_payload          { {} }
  end
end