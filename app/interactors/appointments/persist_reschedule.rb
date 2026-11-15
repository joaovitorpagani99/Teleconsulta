module Appointments
  class PersistReschedule
    include Interactor

    def call
      Appointment.transaction do
        context.professional.lock!
        context.patient.lock!

        context.fail!(error: "schedule_not_available", errors: [ "O profissional nao atende nesse dia." ]) if context.professional.schedule_for(context.scheduled_at.to_date).blank?
        context.fail!(error: "blocked_time", errors: [ "Esse horario esta indisponivel para o profissional." ]) if blocked_time?
        context.fail!(error: "slot_unavailable", errors: [ "Esse horario acabou de ser reservado. Escolha outro." ]) if overlapping_appointment?
        context.fail!(error: "patient_busy", errors: [ I18n.t("appointments.errors.patient_busy") ]) if patient_busy?

        context.appointment.assign_attributes(
          scheduled_at: context.scheduled_at,
          ends_at: context.ends_at,
          session_mode: context.session_mode,
          status: :pending_acceptance,
          cancelled_at: nil
        )

        next if context.appointment.save

        context.fail!(
          error: "invalid_appointment",
          errors: context.appointment.errors.full_messages,
          appointment: context.appointment
        )
      end
    end

    private

    def blocked_time?
      context.professional.professional_time_offs.overlapping(context.scheduled_at, context.ends_at).exists?
    end

    def overlapping_appointment?
      context.professional.appointments.active
             .where.not(id: context.appointment.id)
             .overlapping(context.scheduled_at, context.ends_at)
             .exists?
    end

    def patient_busy?
      context.patient.appointments.active
             .where.not(id: context.appointment.id)
             .overlapping(context.scheduled_at, context.ends_at)
             .exists?
    end
  end
end
