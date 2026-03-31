class AddFullNameAndRoleToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :full_name, :string unless column_exists?(:users, :full_name)
    add_column :users, :role, :integer unless column_exists?(:users, :role)
  end
end
