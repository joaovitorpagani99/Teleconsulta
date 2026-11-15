module Appointments
  class Accept
    include Interactor

    def call
      context.fail!(error: "appointment_required") if appointment.blank?
      context.fail!(error: "actor_required") if actor.blank?
      context.fail!(error: "not_allowed") unless actor == appointment.professional.user
      context.fail!(error: "not_pending") unless appointment.status_pending_acceptance?

      appointment.update!(status: :scheduled)
      post_confirmation_message
      AppointmentMailer.with(appointment:).accepted.deliver_later
    end

    private

    def post_confirmation_message
      conversation = Conversation.find_or_create_by!(patient: appointment.patient, professional: appointment.professional)
      conversation.messages.create!(
        sender: actor,
        body: I18n.t("appointments.accepted_chat_message", scheduled_at: I18n.l(appointment.scheduled_at, format: :long))
      )
    end

    def appointment
      context.appointment
    end

    def actor
      context.actor
    end
  end
end
