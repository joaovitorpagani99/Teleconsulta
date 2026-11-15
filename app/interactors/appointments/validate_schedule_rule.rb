module Appointments
  class ValidateScheduleRule
    include Interactor

    def call
      context.fail!(error: :schedule_not_available) if schedule.blank?

      unless schedule.covers_time?(context.scheduled_at)
        context.fail!(error: :outside_working_hours)
      end

      if schedule.lunch_break_covers?(context.scheduled_at)
        context.fail!(error: :during_lunch_break)
      end

      unless schedule.includes_slot_start?(context.scheduled_at)
        context.fail!(error: :invalid_slot)
      end

      context.ends_at = context.scheduled_at + schedule.slot_duration

      if context.ends_at > schedule.time_range_for(context.scheduled_at.to_date).fetch(:ends_at)
        context.fail!(error: :outside_working_hours)
      end
    end

    private

    def schedule
      context.schedule
    end
  end
end
