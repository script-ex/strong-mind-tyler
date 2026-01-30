class CreateActors < ActiveRecord::Migration[8.1]
  def change
    create_table :actors do |t|
      t.integer :github_id, null: false
      t.string :login, null: false
      t.string :display_login
      t.string :gravatar_id
      t.string :github_url, null: false
      t.string :avatar_url

      t.timestamps
    end

    add_index :actors, :github_id, unique: true
    add_index :actors, :login, unique: true
  end
end
