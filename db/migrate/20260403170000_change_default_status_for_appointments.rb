class ChangeDefaultStatusForAppointments < ActiveRecord::Migration[8.1]
  def change
    change_column_default :appointments, :status, from: 0, to: 2
  end
end
