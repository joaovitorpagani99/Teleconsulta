module Appointments
  class Accept
    include Interactor

    def call
      context.fail!(error: "appointment_required") if appointment.blank?
      context.fail!(error: "actor_required") if actor.blank?
      context.fail!(error: "not_allowed") unless actor == appointment.professional.user
      context.fail!(error: "not_pending") unless appointment.status_pending_acceptance?

      appointment.update!(status: :scheduled)
      AppointmentMailer.with(appointment:).accepted.deliver_later
    end

    private

    def appointment
      context.appointment
    end

    def actor
      context.actor
    end
  end
end
