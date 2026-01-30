class AddOrganizationToRepositories < ActiveRecord::Migration[8.1]
  def change
    add_reference :repositories, :organization, null: true, foreign_key: true
  end
end
