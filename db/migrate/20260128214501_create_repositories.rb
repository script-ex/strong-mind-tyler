class CreateRepositories < ActiveRecord::Migration[8.1]
  def change
    create_table :repositories do |t|
      t.integer :github_id, null: false
      t.string :name, null: false
      t.string :github_url, null: false

      t.timestamps
    end

    add_index :repositories, :github_id, unique: true
    add_index :repositories, :name, unique: true
  end
end
