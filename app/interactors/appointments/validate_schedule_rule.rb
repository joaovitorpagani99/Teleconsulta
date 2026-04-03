module Appointments
  class ValidateScheduleRule
    include Interactor

    def call
      context.fail!(error: "schedule_not_available", errors: [ "O profissional nao atende nesse dia." ]) if schedule.blank?

      unless schedule.covers_time?(context.scheduled_at)
        context.fail!(error: "outside_working_hours", errors: [ "O horario escolhido esta fora do expediente." ])
      end

      if schedule.lunch_break_covers?(context.scheduled_at)
        context.fail!(error: "during_lunch_break", errors: [ "Esse horario coincide com a pausa de almoco do profissional." ])
      end

      unless schedule.includes_slot_start?(context.scheduled_at)
        context.fail!(error: "invalid_slot", errors: [ "Esse horario nao faz parte da agenda disponivel." ])
      end

      context.ends_at = context.scheduled_at + schedule.slot_duration

      if context.ends_at > schedule.time_range_for(context.scheduled_at.to_date).fetch(:ends_at)
        context.fail!(error: "outside_working_hours", errors: [ "O horario escolhido esta fora do expediente." ])
      end
    end

    private

    def schedule
      context.schedule
    end
  end
end
