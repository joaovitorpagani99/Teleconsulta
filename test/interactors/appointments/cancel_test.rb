require "test_helper"

module Appointments
  class CancelTest < ActiveSupport::TestCase
    include ActionMailer::TestHelper

    test "allows patient to cancel own appointment" do
      appointment = appointments(:camila_helena)

      result = Cancel.call(appointment: appointment, actor: appointment.patient.user)

      assert result.success?
      assert appointment.reload.status_cancelled?
      assert appointment.cancelled_at.present?
    end

    test "allows professional to cancel own appointment" do
      appointment = appointments(:rafael_thiago)

      result = Cancel.call(appointment: appointment, actor: appointment.professional.user)

      assert result.success?
      assert appointment.reload.status_cancelled?
    end

    test "blocks unrelated actor" do
      appointment = appointments(:camila_lucas)

      result = Cancel.call(appointment: appointment, actor: users(:professional_user))

      assert result.failure?
      assert_equal "not_allowed", result.error
      assert appointment.reload.status_scheduled?
    end

    test "cancels pending appointment" do
      appointment = appointments(:camila_juliana)
      appointment.update!(status: :pending_acceptance)

      result = Cancel.call(appointment: appointment, actor: appointment.patient.user)

      assert result.success?
      assert appointment.reload.status_cancelled?
    end

    test "cancelling by the patient emails the professional" do
      appointment = appointments(:camila_juliana)

      assert_enqueued_email_with AppointmentMailer, :cancelled, params: { appointment: appointment, recipient: appointment.professional.user } do
        Cancel.call(appointment: appointment, actor: appointment.patient.user)
      end
    end
  end
end
