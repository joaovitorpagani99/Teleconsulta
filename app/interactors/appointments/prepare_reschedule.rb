module Appointments
  class PrepareReschedule
    include Interactor

    def call
      context.fail!(error: "appointment_required", errors: [ "Consulta obrigatoria." ]) if appointment.blank?
      context.fail!(error: "scheduled_at_required", errors: [ "Data e horario obrigatorios." ]) if context.scheduled_at.blank?
      context.fail!(error: "appointment_cancelled", errors: [ "Nao e possivel reagendar uma consulta cancelada." ]) if appointment.status_cancelled?

      context.scheduled_at = parse_scheduled_at(context.scheduled_at)
      context.fail!(error: "invalid_scheduled_at", errors: [ "Data e horario invalidos." ]) if context.scheduled_at.blank?
      context.fail!(error: "scheduled_at_in_past", errors: [ "Escolha um horario futuro para a consulta." ]) unless context.scheduled_at.future?

      context.professional = appointment.professional
      context.patient = appointment.patient
      context.session_mode = context.session_mode.presence || appointment.session_mode
      context.schedule = context.professional.schedule_for(context.scheduled_at.to_date)
    end

    private

    def appointment
      context.appointment
    end

    def parse_scheduled_at(value)
      return value.in_time_zone if value.respond_to?(:in_time_zone)

      Time.zone.parse(value.to_s)
    rescue ArgumentError, TypeError
      nil
    end
  end
end
