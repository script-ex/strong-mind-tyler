require 'rails_helper'
require_relative '../../app/services/github_ingestion_service'

RSpec.describe GitHubIngestionService, type: :service do
  let(:service) { GitHubIngestionService.new }
  let(:sample_push_event) do
    {
      'id' => '1234567890',
      'type' => 'PushEvent',
      'actor' => {
        'id' => 12345,
        'login' => 'testuser',
        'display_login' => 'Test User',
        'gravatar_id' => '',
        'url' => 'https://api.github.com/users/testuser',
        'avatar_url' => 'https://avatars.githubusercontent.com/u/12345?v=4'
      },
      'repo' => {
        'id' => 67890,
        'name' => 'testuser/test-repo',
        'url' => 'https://api.github.com/repos/testuser/test-repo'
      },
      'payload' => {
        'repository_id' => 67890,
        'push_id' => 987654321,
        'ref' => 'refs/heads/main',
        'head' => 'abc123def456',
        'before' => 'def456abc123'
      },
      'public' => true,
      'created_at' => '2026-01-28T15:00:00Z'
    }
  end

  let(:sample_non_push_event) do
    {
      'id' => '1234567891',
      'type' => 'WatchEvent',
      'actor' => {
        'id' => 12346,
        'login' => 'watcher',
        'display_login' => 'Watcher',
        'gravatar_id' => '',
        'url' => 'https://api.github.com/users/watcher',
        'avatar_url' => 'https://avatars.githubusercontent.com/u/12346?v=4'
      },
      'repo' => {
        'id' => 67891,
        'name' => 'testuser/another-repo',
        'url' => 'https://api.github.com/repos/testuser/another-repo'
      },
      'payload' => {
        'action' => 'started'
      },
      'public' => true,
      'created_at' => '2026-01-28T15:01:00Z'
    }
  end

  before do
    # Clear any existing ETags
    service.instance_variable_set(:@etags, {})
    
    # Stub all HTTP calls to prevent real API calls
    stub_request(:get, "https://api.github.com/events")
      .with(
        headers: {
          'Accept' => 'application/vnd.github+json',
          'X-GitHub-Api-Version' => '2022-11-28'
        },
        query: { per_page: 100, page: 1 }
      )
      .to_return(
        status: 200,
        body: [sample_push_event, sample_non_push_event].to_json,
        headers: {
          'ETag' => '"test-etag-123"',
          'X-Poll-Interval' => '60',
          'Content-Type' => 'application/json'
        }
      )
  end

  describe '#process_push_event' do
    context 'with valid event data' do
      it 'creates associated records if they dont exist' do
        expect { service.send(:process_push_event, sample_push_event) }
          .to change(Actor, :count).by(1)
          .and change(Repository, :count).by(1)
          .and change(PushEvent, :count).by(1)
      end

      it 'uses existing records if they exist' do
        # Create existing actor and repository
        existing_actor = create(:actor, github_id: 12345, login: 'existing_user')
        existing_repository = create(:repository, github_id: 67890, name: 'existing/repo')

        expect { service.send(:process_push_event, sample_push_event) }
          .to change(PushEvent, :count).by(1)
          .and change(Actor, :count).by(0)
          .and change(Repository, :count).by(0)

        push_event = PushEvent.last
        expect(push_event.actor).to eq(existing_actor)
        expect(push_event.repository).to eq(existing_repository)
      end

      it 'creates records with correct attributes' do
        service.send(:process_push_event, sample_push_event)

        actor = Actor.first
        expect(actor.github_id).to eq(12345)
        expect(actor.login).to eq('testuser')
        expect(actor.display_login).to eq('Test User')

        repository = Repository.first
        expect(repository.github_id).to eq(67890)
        expect(repository.name).to eq('testuser/test-repo')

        push_event = PushEvent.first
        expect(push_event.github_id).to eq('1234567890')
        expect(push_event.push_id).to eq(987654321)
        expect(push_event.ref).to eq('refs/heads/main')
      end
    end

    context 'with invalid event data' do
      let(:invalid_event) { sample_push_event.merge('actor' => nil) }

      it 'handles errors gracefully' do
        expect { service.send(:process_push_event, invalid_event) }
          .not_to change(PushEvent, :count)
      end
    end

    context 'when event already exists' do
      before do
        # Create the event first
        actor = create(:actor, github_id: 12345)
        repository = create(:repository, github_id: 67890)
        create(:push_event, github_id: '1234567890', actor: actor, repository: repository)
      end

      it 'skips duplicate events' do
        expect { service.send(:process_push_event, sample_push_event) }
          .not_to change(PushEvent, :count)
      end
    end
  end

  describe '#fetch_events_page' do
    it 'stores ETag from response' do
      service.send(:fetch_events_page, 1)
      
      expect(service.instance_variable_get(:@etags)['events']).to eq('"test-etag-123"')
    end

    it 'uses ETag in subsequent requests' do
      service.instance_variable_set(:@etags, { 'events' => '"stored-etag-456"' })
      
      # Stub the request with ETag
      stub_request(:get, "https://api.github.com/events")
        .with(
          headers: {
            'Accept' => 'application/vnd.github+json',
            'X-GitHub-Api-Version' => '2022-11-28',
            'If-None-Match' => '"stored-etag-456"'
          },
          query: { per_page: 100, page: 1 }
        )
        .to_return(
          status: 200,
          body: [sample_push_event].to_json,
          headers: {
            'ETag' => '"test-etag-456"',
            'X-Poll-Interval' => '60',
            'Content-Type' => 'application/json'
          }
        )

      service.send(:fetch_events_page, 1)
    end
  end

  describe 'integration test' do
    it 'can process a single event end-to-end' do
      # Clear the existing stub and create a new one for this test
      WebMock.reset!
      stub_request(:get, "https://api.github.com/events")
        .with(
          headers: {
            'Accept' => 'application/vnd.github+json',
            'X-GitHub-Api-Version' => '2022-11-28'
          },
          query: { per_page: 100, page: 1 }
        )
        .to_return(
          status: 200,
          body: [sample_push_event].to_json,
          headers: {
            'ETag' => '"test-etag-123"',
            'X-Poll-Interval' => '60',
            'Content-Type' => 'application/json'
          }
        )

      result = service.ingest

      expect(result[:processed]).to eq(1)
      expect(result[:failed]).to eq(0)
      expect(PushEvent.count).to eq(1)
      expect(Actor.count).to eq(1)
      expect(Repository.count).to eq(1)
    end
  end
end
