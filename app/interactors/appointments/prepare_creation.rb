module Appointments
  class PrepareCreation
    include Interactor

    def call
      context.fail!(error: :patient_required) if context.patient.blank?
      context.fail!(error: :professional_required) if context.professional.blank?
      context.fail!(error: :scheduled_at_required) if context.scheduled_at.blank?

      context.scheduled_at = parse_scheduled_at(context.scheduled_at)
      context.fail!(error: :invalid_scheduled_at) if context.scheduled_at.blank?
      context.fail!(error: :scheduled_at_in_past) unless context.scheduled_at.future?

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
