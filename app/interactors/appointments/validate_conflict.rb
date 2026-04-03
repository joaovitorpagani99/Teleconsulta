module Appointments
  class ValidateConflict
    include Interactor

    def call
      return unless context.professional.appointments.scheduled.overlapping(context.scheduled_at, context.ends_at).exists?

      context.fail!(error: "slot_unavailable", errors: [ "Esse horario acabou de ser reservado. Escolha outro." ])
    end
  end
end
