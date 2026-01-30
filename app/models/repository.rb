# == Schema Information
#
# Table name: repositories
#
#  id             :integer          not null, primary key
#  github_id      :integer          not null
#  name           :string           not null
#  github_url     :string           not null
#  organization_id:integer
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#
# Indexes
#
#  index_repositories_on_github_id       (github_id) UNIQUE
#  index_repositories_on_name            (name) UNIQUE
#  index_repositories_on_organization_id (organization_id)
#  fk_rails_...  (organization_id => organizations.id)
#

class Repository < ApplicationRecord
  # A Repository represents a GitHub repository where push events occur
  belongs_to :organization, optional: true
  has_many :push_events, dependent: :destroy

  validates :github_id, presence: true, uniqueness: true
  validates :name, presence: true, uniqueness: true
  validates :github_url, presence: true
end
