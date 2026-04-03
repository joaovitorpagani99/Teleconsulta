module Appointments
  class Cancel
    include Interactor

    def call
      context.fail!(error: "appointment_required") if appointment.blank?
      context.fail!(error: "actor_required") if actor.blank?
      context.fail!(error: "not_allowed") unless allowed_to_cancel?

      appointment.update!(
        status: :cancelled,
        cancelled_at: Time.current
      )
    end

    private

    def appointment
      context.appointment
    end

    def actor
      context.actor
    end

    def allowed_to_cancel?
      return true if actor == appointment.patient.user
      return true if actor == appointment.professional.user

      false
    end
  end
end
