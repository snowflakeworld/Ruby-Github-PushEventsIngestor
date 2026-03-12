require "rails_helper"

RSpec.describe PushEvent, type: :model do
  describe "validations" do
    it { should validate_presence_of(:github_event_id) }
    it { should validate_presence_of(:raw_payload) }
    it { should validate_uniqueness_of(:github_event_id) }
    it { should validate_inclusion_of(:enrichment_status).in_array(%w[pending enriched failed skipped]) }
  end

  describe "associations" do
    it { should belong_to(:actor).optional }
    it { should belong_to(:repository).optional }
  end

  describe ".build_from_github" do
    let(:raw_event) do
      {
        "id"    => "abc123",
        "type"  => "PushEvent",
        "actor" => { "id" => 1, "login" => "octocat", "url" => "https://api.github.com/users/octocat" },
        "repo"  => { "id" => 1, "name" => "octocat/Hello-World", "url" => "https://api.github.com/repos/octocat/Hello-World" },
        "payload" => {
          "push_id" => 12345,
          "ref"     => "refs/heads/main",
          "head"    => "abc",
          "before"  => "def",
          "size"    => 3
        }
      }
    end

    subject(:event) { PushEvent.build_from_github(raw_event) }

    it "maps github_event_id" do
      expect(event.github_event_id).to eq("abc123")
    end

    it "maps repository_identifier" do
      expect(event.repository_identifier).to eq("octocat/Hello-World")
    end

    it "maps push_id" do
      expect(event.push_id).to eq(12345)
    end

    it "maps ref" do
      expect(event.ref).to eq("refs/heads/main")
    end

    it "maps head" do
      expect(event.head).to eq("abc")
    end

    it "maps before" do
      expect(event.before).to eq("def")
    end

    it "sets enrichment_status to pending" do
      expect(event.enrichment_status).to eq("pending")
    end

    it "stores raw_payload" do
      expect(event.raw_payload).to eq(raw_event)
    end
  end

  describe "scopes" do
    before do
      create(:push_event, enrichment_status: "pending")
      create(:push_event, :enriched)
      create(:push_event, :failed)
    end

    it ".pending_enrichment returns only pending" do
      expect(PushEvent.pending_enrichment.count).to eq(1)
    end

    it ".enriched returns only enriched" do
      expect(PushEvent.enriched.count).to eq(1)
    end
  end

  describe "#mark_enriched!" do
    let(:event)  { create(:push_event) }
    let(:actor)  { create(:actor) }
    let(:repo)   { create(:repository) }

    it "updates enrichment_status to enriched" do
      event.mark_enriched!(actor, repo)
      expect(event.reload.enrichment_status).to eq("enriched")
    end

    it "sets enriched_at" do
      event.mark_enriched!(actor, repo)
      expect(event.reload.enriched_at).to be_present
    end
  end

  describe "#mark_enrichment_failed!" do
    let(:event) { create(:push_event, enrichment_attempts: 0) }

    it "increments enrichment_attempts" do
      event.mark_enrichment_failed!("some error")
      expect(event.reload.enrichment_attempts).to eq(1)
    end

    it "sets status to failed after 3 attempts" do
      event.update!(enrichment_attempts: 2)
      event.mark_enrichment_failed!("some error")
      expect(event.reload.enrichment_status).to eq("failed")
    end

    it "keeps status pending before 3 attempts" do
      event.mark_enrichment_failed!("some error")
      expect(event.reload.enrichment_status).to eq("pending")
    end
  end
end