class CreateOrganizations < ActiveRecord::Migration[8.1]
  def change
    create_table :organizations do |t|
      t.integer :github_id, null: false
      t.string :login, null: false
      t.string :github_url, null: false
      t.string :avatar_url

      t.timestamps
    end

    add_index :organizations, :github_id, unique: true
    add_index :organizations, :login, unique: true
  end
end
