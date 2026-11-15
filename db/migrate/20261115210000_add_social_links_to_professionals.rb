class AddSocialLinksToProfessionals < ActiveRecord::Migration[8.1]
  def change
    add_column :professionals, :instagram_url, :string
    add_column :professionals, :linkedin_url, :string
  end
end
