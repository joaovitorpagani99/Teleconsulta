require "test_helper"
require "turbo/broadcastable/test_helper"

module Appointments
  class AcceptTest < ActiveSupport::TestCase
    include ActionMailer::TestHelper
    include Turbo::Broadcastable::TestHelper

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

    test "accepting posts the confirmation in the conversation" do
      appointment = appointments(:camila_juliana)
      appointment.update!(status: :pending_acceptance)

      Accept.call(appointment: appointment, actor: appointment.professional.user)

      message = Conversation.find_by!(patient: appointment.patient, professional: appointment.professional).messages.last
      assert_equal appointment.professional.user, message.sender
      assert_match "Consulta confirmada para", message.body
    end

    test "accepting refreshes the patient appointment pages" do
      appointment = appointments(:camila_juliana)
      appointment.update!(status: :pending_acceptance)

      assert_turbo_stream_broadcasts [ appointment.patient.user, :appointments ] do
        Accept.call(appointment: appointment, actor: appointment.professional.user)
      end
    end
  end
end
