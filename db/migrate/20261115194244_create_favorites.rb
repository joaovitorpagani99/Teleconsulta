class CreateFavorites < ActiveRecord::Migration[8.1]
  def change
    create_table :favorites do |t|
      t.references :patient, null: false, foreign_key: true
      t.references :professional, null: false, foreign_key: true
      t.timestamps
    end

    add_index :favorites, %i[patient_id professional_id], unique: true
  end
end
