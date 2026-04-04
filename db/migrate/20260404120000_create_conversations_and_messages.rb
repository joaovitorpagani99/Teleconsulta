class CreateConversationsAndMessages < ActiveRecord::Migration[8.1]
  def change
    create_table :conversations do |t|
      t.references :patient, null: false, foreign_key: true
      t.references :professional, null: false, foreign_key: true

      t.timestamps
    end

    add_index :conversations, [ :patient_id, :professional_id ], unique: true

    create_table :messages do |t|
      t.references :conversation, null: false, foreign_key: true
      t.references :sender, null: false, foreign_key: { to_table: :users }
      t.text :body, null: false

      t.timestamps
    end
  end
end
