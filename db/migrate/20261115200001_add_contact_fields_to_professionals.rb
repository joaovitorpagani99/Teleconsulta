class AddContactFieldsToProfessionals < ActiveRecord::Migration[8.1]
  def change
    add_column :professionals, :phone_country_code, :string, default: "+55", null: false
    add_column :professionals, :country, :string
  end
end
