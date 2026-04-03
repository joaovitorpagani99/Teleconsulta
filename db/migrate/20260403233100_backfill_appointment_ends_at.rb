class BackfillAppointmentEndsAt < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      UPDATE appointments
      SET ends_at = scheduled_at + INTERVAL '60 minutes'
      WHERE ends_at IS NULL
    SQL

    change_column_null :appointments, :ends_at, false
  end

  def down
    change_column_null :appointments, :ends_at, true
  end
end
