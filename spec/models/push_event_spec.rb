require 'rails_helper'

RSpec.describe PushEvent, type: :model do
  it 'creates a valid push event' do
    event = create(:push_event)
    expect(event).to be_valid
  end

  it 'requires github_id' do
    event = build(:push_event, github_id: nil)
    expect(event).not_to be_valid
  end

  it 'belongs to actor' do
    event = create(:push_event)
    expect(event.actor).to be_present
  end

  it 'belongs to repository' do
    event = create(:push_event)
    expect(event.repository).to be_present
  end

  it 'can belong to organization (optional)' do
    event = build(:push_event)
    expect(event).to respond_to(:organization)
  end
end
