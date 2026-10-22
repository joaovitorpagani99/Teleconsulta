class CreateAppointments < ActiveRecord::Migration[8.1]
  def change
    create_table :appointments do |t|
      t.references :patient, null: false, foreign_key: true
      t.references :professional, null: false, foreign_key: true
      t.datetime :scheduled_at, null: false
      t.integer :session_mode, null: false, default: 0
      t.integer :status, null: false, default: 2

      t.timestamps
    end

    add_index :appointments, [ :patient_id, :scheduled_at ]
    add_index :appointments, [ :professional_id, :scheduled_at ], unique: true
  end
end
