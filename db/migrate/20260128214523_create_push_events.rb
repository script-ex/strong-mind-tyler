class CreatePushEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :push_events do |t|
      t.string :github_id, null: false
      t.references :actor, null: false, foreign_key: true
      t.references :repository, null: false, foreign_key: true
      t.integer :push_id, null: false
      t.string :ref, null: false
      t.string :head, null: false
      t.string :before, null: false
      t.json :raw_payload, null: false
      t.datetime :event_created_at, null: false

      t.timestamps
    end

    add_index :push_events, :github_id, unique: true
    add_index :push_events, :push_id
    add_index :push_events, :event_created_at
    add_index :push_events, [ :actor_id, :event_created_at ]
    add_index :push_events, [ :repository_id, :event_created_at ]
  end
end
