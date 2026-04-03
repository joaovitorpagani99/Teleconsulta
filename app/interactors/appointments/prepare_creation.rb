module Appointments
  class PrepareCreation
    include Interactor

    def call
      context.fail!(error: "patient_required", errors: [ "Paciente obrigatorio." ]) if context.patient.blank?
      context.fail!(error: "professional_required", errors: [ "Profissional obrigatorio." ]) if context.professional.blank?
      context.fail!(error: "scheduled_at_required", errors: [ "Data e horario obrigatorios." ]) if context.scheduled_at.blank?

      context.scheduled_at = parse_scheduled_at(context.scheduled_at)
      context.fail!(error: "invalid_scheduled_at", errors: [ "Data e horario invalidos." ]) if context.scheduled_at.blank?
      context.fail!(error: "scheduled_at_in_past", errors: [ "Escolha um horario futuro para a consulta." ]) unless context.scheduled_at.future?

      context.session_mode = context.session_mode.presence || "video_call"
      context.schedule = context.professional.schedule_for(context.scheduled_at.to_date)
    end

    private

    def parse_scheduled_at(value)
      return value.in_time_zone if value.respond_to?(:in_time_zone)

      Time.zone.parse(value.to_s)
    rescue ArgumentError, TypeError
      nil
    end
  end
end
