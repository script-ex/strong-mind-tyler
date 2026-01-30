class ChangePushIdToBigIntInPushEvents < ActiveRecord::Migration[8.1]
  def change
    change_column :push_events, :push_id, :bigint
  end
end
