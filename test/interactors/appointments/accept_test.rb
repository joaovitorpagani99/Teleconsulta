require "test_helper"

module Appointments
  class AcceptTest < ActiveSupport::TestCase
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
  end
end
