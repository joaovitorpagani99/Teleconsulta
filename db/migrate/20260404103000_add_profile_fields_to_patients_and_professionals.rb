class AddProfileFieldsToPatientsAndProfessionals < ActiveRecord::Migration[8.1]
  def change
    change_table :patients, bulk: true do |t|
      t.text :bio
      t.string :location
      t.boolean :needs_specialized_care, null: false, default: false
      t.string :associated_conditions, null: false, default: ""
    end

    add_column :professionals, :location, :string
  end
end
