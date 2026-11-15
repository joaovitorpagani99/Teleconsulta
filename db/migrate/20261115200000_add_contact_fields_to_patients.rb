class AddContactFieldsToPatients < ActiveRecord::Migration[8.1]
  def change
    add_column :patients, :phone_country_code, :string, default: "+55", null: false
    add_column :patients, :country, :string
  end
end
