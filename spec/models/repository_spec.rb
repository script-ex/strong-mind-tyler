require 'rails_helper'

RSpec.describe Repository, type: :model do
  it 'creates a valid repository' do
    repo = create(:repository)
    expect(repo).to be_valid
  end

  it 'requires github_id' do
    repo = build(:repository, github_id: nil)
    expect(repo).not_to be_valid
  end

  it 'belongs to organization (optional)' do
    repo = build(:repository)
    expect(repo).to respond_to(:organization)
  end

  it 'has many push events' do
    repo = create(:repository)
    expect(repo).to respond_to(:push_events)
  end
end
