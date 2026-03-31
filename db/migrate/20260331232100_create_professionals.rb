class CreateProfessionals < ActiveRecord::Migration[8.1]
  def change
    create_table :professionals do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.string :full_name, null: false
      t.string :crp, null: false
      t.string :phone
      t.text :bio
      t.string :specialties, null: false, default: ""
      t.integer :session_price_cents, null: false, default: 0
      t.boolean :published, null: false, default: false

      t.timestamps
    end

    add_index :professionals, :crp, unique: true
    add_index :professionals, :published
  end
end
