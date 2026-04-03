require "test_helper"

module Appointments
  class RescheduleTest < ActiveSupport::TestCase
    test "reschedules appointment successfully" do
      appointment = appointments(:camila_juliana)
      selected_date = appointment.professional.available_schedule_for_month(
        Date.current.beginning_of_month,
        excluded_appointment: appointment
      ).keys.sort.first
      selected_time = appointment.professional.available_times_for(
        selected_date,
        excluded_appointment: appointment
      ).values.flatten.first
      new_scheduled_at = Time.zone.parse("#{selected_date} #{selected_time}")

      result = Reschedule.call(
        appointment: appointment,
        scheduled_at: new_scheduled_at,
        session_mode: "phone_call"
      )

      assert result.success?
      assert_equal new_scheduled_at.to_i, appointment.reload.scheduled_at.to_i
      assert appointment.session_mode_phone_call?
    end

    test "does not reschedule to conflicting slot" do
      appointment = appointments(:camila_helena)
      conflicting_date = appointment.professional.available_schedule_for_month(
        Date.current.beginning_of_month,
        excluded_appointment: appointment
      ).keys.sort.first
      conflicting_time = appointment.professional.available_times_for(
        conflicting_date,
        excluded_appointment: appointment
      ).values.flatten.first
      conflicting_start = Time.zone.parse("#{conflicting_date} #{conflicting_time}")

      conflicting_appointment = Appointment.create!(
        patient: patients(:rafael),
        professional: appointment.professional,
        scheduled_at: conflicting_start,
        ends_at: conflicting_start + 60.minutes,
        session_mode: :video_call,
        status: :scheduled
      )

      result = Reschedule.call(
        appointment: appointment,
        scheduled_at: conflicting_appointment.scheduled_at,
        session_mode: "video_call"
      )

      assert result.failure?
      assert_equal "slot_unavailable", result.error
      assert_equal appointments(:camila_helena).scheduled_at.to_i, appointment.reload.scheduled_at.to_i
    end
  end
end
