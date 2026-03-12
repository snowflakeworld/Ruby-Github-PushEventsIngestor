require "rails_helper"

RSpec.describe EventIngestor do
  subject(:ingestor) { described_class.new(client: mock_client) }

  let(:mock_client) { instance_double(GithubClient) }

  let(:push_event_payload) do
    {
      "id"    => "evt_001",
      "type"  => "PushEvent",
      "actor" => { "id" => 1, "login" => "octocat", "url" => "https://api.github.com/users/octocat" },
      "repo"  => { "id" => 1, "name" => "octocat/Hello-World", "url" => "https://api.github.com/repos/octocat/Hello-World" },
      "payload" => {
        "push_id" => 999,
        "ref"     => "refs/heads/main",
        "head"    => "abc123",
        "before"  => "def456",
        "size"    => 2
      }
    }
  end

  let(:non_push_event) do
    { "id" => "evt_002", "type" => "WatchEvent" }
  end

  describe "#run" do
    context "with mixed event types" do
      before do
        allow(mock_client).to receive(:public_events).and_return([push_event_payload, non_push_event])
        allow(EnrichEventWorker).to receive(:perform_async)
      end

      it "only persists PushEvents" do
        expect { ingestor.run }.to change(PushEvent, :count).by(1)
      end

      it "enqueues enrichment for each ingested event" do
        ingestor.run
        expect(EnrichEventWorker).to have_received(:perform_async).once
      end

      it "returns correct counts" do
        result = ingestor.run
        expect(result[:ingested]).to eq(1)
        expect(result[:skipped]).to eq(0)
        expect(result[:errors]).to eq(0)
      end
    end

    context "with duplicate events (idempotency)" do
      before do
        create(:push_event, github_event_id: "evt_001")
        allow(mock_client).to receive(:public_events).and_return([push_event_payload])
        allow(EnrichEventWorker).to receive(:perform_async)
      end

      it "does not create duplicate records" do
        expect { ingestor.run }.not_to change(PushEvent, :count)
      end

      it "reports skipped count" do
        result = ingestor.run
        expect(result[:skipped]).to eq(1)
      end

      it "does not enqueue enrichment for duplicates" do
        ingestor.run
        expect(EnrichEventWorker).not_to have_received(:perform_async)
      end
    end

    context "when rate limited" do
      before do
        allow(mock_client).to receive(:public_events).and_raise(GithubClient::RateLimitError, "Rate limited")
      end

      it "does not raise" do
        expect { ingestor.run }.not_to raise_error
      end

      it "returns rate_limited flag" do
        result = ingestor.run
        expect(result[:rate_limited]).to be true
      end
    end

    context "when response is not modified" do
      before do
        allow(mock_client).to receive(:public_events).and_raise(GithubClient::NotModifiedError.new([]))
      end

      it "does not raise" do
        expect { ingestor.run }.not_to raise_error
      end

      it "returns not_modified flag" do
        result = ingestor.run
        expect(result[:not_modified]).to be true
      end
    end

    context "when API returns nil" do
      before do
        allow(mock_client).to receive(:public_events).and_return(nil)
      end

      it "returns zero counts without error" do
        result = ingestor.run
        expect(result[:ingested]).to eq(0)
      end
    end
  end
end
