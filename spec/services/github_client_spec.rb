require "rails_helper"

RSpec.describe GithubClient do
  subject(:client) { described_class.new }

  let(:base_url) { "https://api.github.com" }

  describe "#public_events" do
    context "when request succeeds" do
      before do
        stub_request(:get, "#{base_url}/events")
          .to_return(
            status: 200,
            body: [{ "id" => "1", "type" => "PushEvent" }].to_json,
            headers: {
              "Content-Type"          => "application/json",
              "X-RateLimit-Limit"     => "60",
              "X-RateLimit-Remaining" => "59",
              "X-RateLimit-Reset"     => (Time.now + 3600).to_i.to_s
            }
          )
      end

      it "returns parsed events array" do
        result = client.public_events
        expect(result).to be_an(Array)
        expect(result.first["type"]).to eq("PushEvent")
      end
    end

    context "when rate limited (429)" do
      before do
        stub_request(:get, "#{base_url}/events")
          .to_return(
            status: 429,
            headers: {
              "X-RateLimit-Remaining" => "0",
              "X-RateLimit-Reset"     => (Time.now + 60).to_i.to_s
            }
          )
      end

      it "raises RateLimitError" do
        expect { client.public_events }.to raise_error(GithubClient::RateLimitError)
      end
    end

    context "when response is 304 Not Modified" do
      before do
        # First request caches the ETag
        stub_request(:get, "#{base_url}/events")
          .to_return(
            status: 200,
            body: [].to_json,
            headers: {
              "Content-Type" => "application/json",
              "ETag"         => '"abc123"',
              "X-RateLimit-Remaining" => "59",
              "X-RateLimit-Reset"     => (Time.now + 3600).to_i.to_s
            }
          )
        client.public_events  # prime the cache

        stub_request(:get, "#{base_url}/events")
          .with(headers: { "If-None-Match" => '"abc123"' })
          .to_return(status: 304, body: "")
      end

      it "raises NotModifiedError" do
        expect { client.public_events }.to raise_error(GithubClient::NotModifiedError)
      end
    end

    context "when response is 404" do
      before do
        stub_request(:get, "#{base_url}/events")
          .to_return(status: 404, body: "")
      end

      it "returns nil" do
        expect(client.public_events).to be_nil
      end
    end
  end
end
