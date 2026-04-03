class CreateProfessionalSchedulesAndTimeOffs < ActiveRecord::Migration[8.1]
  def change
    create_table :professional_schedules do |t|
      t.references :professional, null: false, foreign_key: true
      t.integer :weekday, null: false
      t.time :starts_at, null: false
      t.time :ends_at, null: false
      t.integer :slot_duration_minutes, null: false, default: 60
      t.integer :break_duration_minutes, null: false, default: 15
      t.time :lunch_starts_at
      t.time :lunch_ends_at
      t.boolean :active, null: false, default: true

      t.timestamps
    end

    add_index :professional_schedules, [ :professional_id, :weekday ], unique: true

    create_table :professional_time_offs do |t|
      t.references :professional, null: false, foreign_key: true
      t.datetime :starts_at, null: false
      t.datetime :ends_at, null: false
      t.integer :kind, null: false, default: 0
      t.string :notes

      t.timestamps
    end

    add_index :professional_time_offs, [ :professional_id, :starts_at, :ends_at ], name: "index_professional_time_offs_on_professional_and_range"

    change_table :appointments, bulk: true do |t|
      t.datetime :ends_at
      t.datetime :cancelled_at
    end
  end
end
