# == Schema Information
#
# Table name: push_events
#
#  id                :integer          not null, primary key
#  github_id         :string           not null
#  actor_id          :integer          not null, foreign_key
#  repository_id     :integer          not null, foreign_key
#  organization_id   :integer
#  push_id           :integer          not null
#  ref               :string           not null
#  head              :string           not null
#  before            :string           not null
#  raw_payload       :json             not null
#  event_created_at  :datetime         not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#
# Indexes
#
#  index_push_events_on_actor_id_and_event_created_at  (actor_id, event_created_at)
#  index_push_events_on_event_created_at               (event_created_at)
#  index_push_events_on_github_id                      (github_id) UNIQUE
#  index_push_events_on_organization_id                (organization_id)
#  index_push_events_on_push_id                        (push_id)
#  index_push_events_on_repository_id_and_event_created_at (repository_id, event_created_at)
#  fk_rails_...  (actor_id => actors.id)
#  fk_rails_...  (organization_id => organizations.id)
#  fk_rails_...  (repository_id => repositories.id)
#

class PushEvent < ApplicationRecord
  # A PushEvent represents a GitHub push event with structured data and raw payload
  belongs_to :actor
  belongs_to :repository
  belongs_to :organization, optional: true

  validates :github_id, presence: true, uniqueness: true
  validates :push_id, presence: true
  validates :ref, presence: true
  validates :head, presence: true
  validates :before, presence: true
  validates :raw_payload, presence: true
  validates :event_created_at, presence: true

  # Scope for recent events (based on GitHub event time)
  scope :recent, ->(hours = 24) { where("event_created_at >= ?", hours.hours.ago) }

  # Scope for specific repository
  scope :for_repository, ->(repository) { where(repository: repository) }

  # Scope for specific actor
  scope :for_actor, ->(actor) { where(actor: actor) }

  # Scope for specific organization
  scope :for_organization, ->(organization) { where(organization: organization) }
end
