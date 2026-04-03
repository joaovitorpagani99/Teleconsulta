module Appointments
  class ValidateConflict
    include Interactor

    def call
      conflicting_scope = context.professional.appointments.scheduled.overlapping(context.scheduled_at, context.ends_at)
      conflicting_scope = conflicting_scope.where.not(id: context.appointment.id) if context.appointment.present?
      return unless conflicting_scope.exists?

      context.fail!(error: "slot_unavailable", errors: [ "Esse horario acabou de ser reservado. Escolha outro." ])
    end
  end
end
