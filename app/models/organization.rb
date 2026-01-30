# == Schema Information
#
# Table name: organizations
#
#  id          :integer          not null, primary key
#  github_id   :integer          not null
#  login       :string           not null
#  github_url  :string           not null
#  avatar_url  :string
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
# Indexes
#
#  index_organizations_on_github_id  (github_id) UNIQUE
#  index_organizations_on_login       (login) UNIQUE
#

class Organization < ApplicationRecord
  # An Organization represents a GitHub organization that owns repositories
  has_many :repositories, dependent: :destroy
  has_many :push_events, dependent: :nullify

  validates :github_id, presence: true, uniqueness: true
  validates :login, presence: true, uniqueness: true
  validates :github_url, presence: true
end
