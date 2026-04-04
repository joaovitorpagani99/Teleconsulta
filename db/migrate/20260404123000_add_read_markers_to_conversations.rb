class AddReadMarkersToConversations < ActiveRecord::Migration[8.1]
  def change
    add_column :conversations, :patient_last_read_at, :datetime
    add_column :conversations, :professional_last_read_at, :datetime
  end
end
