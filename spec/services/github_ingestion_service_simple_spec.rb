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

  describe '#process_push_event' do
    context 'with valid event data' do
      it 'creates associated records if they dont exist' do
        expect { service.send(:process_push_event, sample_push_event) }
          .to change(Actor, :count).by(1)
          .and change(Repository, :count).by(1)
          .and change(PushEvent, :count).by(1)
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

  describe 'basic functionality' do
    it 'can be instantiated' do
      expect(service).to be_a(GitHubIngestionService)
    end

    it 'has initial empty etags' do
      expect(service.instance_variable_get(:@etags)).to eq({})
    end
  end

  describe 'error handling' do
    let(:invalid_event) { sample_push_event.merge('actor' => nil) }

    it 'handles invalid event data gracefully' do
      expect { service.send(:process_push_event, invalid_event) }
        .not_to change(PushEvent, :count)
    end
  end
end
