require "test_helper"

module Appointments
  class AcceptTest < ActiveSupport::TestCase
    include ActionMailer::TestHelper

    test "professional accepts pending appointment" do
      appointment = appointments(:camila_juliana)
      appointment.update!(status: :pending_acceptance)

      result = Accept.call(appointment: appointment, actor: appointment.professional.user)

      assert result.success?
      assert appointment.reload.status_scheduled?
    end

    test "rejects acceptance by non professional actor" do
      appointment = appointments(:camila_juliana)
      appointment.update!(status: :pending_acceptance)

      result = Accept.call(appointment: appointment, actor: appointment.patient.user)

      assert result.failure?
      assert_equal "not_allowed", result.error
      assert appointment.reload.status_pending_acceptance?
    end

    test "accepting emails the patient" do
      appointment = appointments(:camila_juliana)
      appointment.update!(status: :pending_acceptance)

      assert_enqueued_email_with AppointmentMailer, :accepted, params: { appointment: appointment } do
        Accept.call(appointment: appointment, actor: appointment.professional.user)
      end
    end
  end
end
