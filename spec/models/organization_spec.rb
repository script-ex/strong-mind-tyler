require 'rails_helper'

RSpec.describe Organization, type: :model do
  it 'creates a valid organization' do
    org = create(:organization)
    expect(org).to be_valid
  end

  it 'requires github_id' do
    org = build(:organization, github_id: nil)
    expect(org).not_to be_valid
  end

  it 'has many repositories' do
    org = create(:organization)
    expect(org).to respond_to(:repositories)
  end
end
