module Appointments
  class ValidateTimeOff
    include Interactor

    def call
      return unless context.professional.professional_time_offs.overlapping(context.scheduled_at, context.ends_at).exists?

      context.fail!(error: "blocked_time", errors: [ "Esse horario esta indisponivel para o profissional." ])
    end
  end
end
