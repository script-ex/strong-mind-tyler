# == Schema Information
#
# Table name: actors
#
#  id           :integer          not null, primary key
#  github_id     :integer          not null
#  login         :string           not null
#  display_login :string
#  gravatar_id   :string
#  github_url    :string           not null
#  avatar_url    :string
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
# Indexes
#
#  index_actors_on_github_id  (github_id) UNIQUE
#  index_actors_on_login      (login) UNIQUE
#

class Actor < ApplicationRecord
  # An Actor represents a GitHub user who performs actions
  has_many :push_events, dependent: :destroy

  validates :github_id, presence: true, uniqueness: true
  validates :login, presence: true, uniqueness: true
  validates :github_url, presence: true
end
