require 'rails_helper'

RSpec.describe Actor, type: :model do
  it 'creates a valid actor' do
    actor = create(:actor)
    expect(actor).to be_valid
  end

  it 'requires github_id' do
    actor = build(:actor, github_id: nil)
    expect(actor).not_to be_valid
  end

  it 'has many push events' do
    actor = create(:actor)
    expect(actor).to respond_to(:push_events)
  end
end
