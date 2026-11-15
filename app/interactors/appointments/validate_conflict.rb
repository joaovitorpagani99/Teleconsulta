module Appointments
  class ValidateConflict
    include Interactor

    def call
      if conflicting(context.professional.appointments).exists?
        context.fail!(error: :slot_unavailable)
      end

      return unless conflicting(context.patient.appointments).exists?

      context.fail!(error: :patient_busy)
    end

    private

    def conflicting(appointments)
      scope = appointments.active.overlapping(context.scheduled_at, context.ends_at)
      context.appointment.present? ? scope.where.not(id: context.appointment.id) : scope
    end
  end
end
