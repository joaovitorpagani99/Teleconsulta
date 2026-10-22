class ChangeDefaultStatusForAppointments < ActiveRecord::Migration[8.1]
  def change
    # Em bancos novos, CreateAppointments roda depois e ja define o default 2.
    return unless table_exists?(:appointments)

    change_column_default :appointments, :status, from: 0, to: 2
  end
end
