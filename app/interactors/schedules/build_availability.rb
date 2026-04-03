module Schedules
  class BuildAvailability
    include Interactor

    DAY_PARTS = {
      morning: (0...12),
      afternoon: (12...18),
      night: (18...24)
    }.freeze

    def call
      context.fail!(error: "professional_required") if professional.blank?
      context.fail!(error: "month_required") if month.blank?

      context.month = month.beginning_of_month
      context.slots_by_date = build_slots_by_date
    end

    private

    def professional
      context.professional
    end

    def month
      context.month
    end

    def excluded_appointment
      context.excluded_appointment
    end

    def build_slots_by_date
      (context.month.beginning_of_month..context.month.end_of_month).each_with_object({}) do |date, slots|
        schedule = professional.schedule_for(date)
        next unless schedule

        available_slots = slots_for(date, schedule)
        next if available_slots.values.all?(&:blank?)

        slots[date] = available_slots
      end
    end

    def slots_for(date, schedule)
      daily_range = schedule.time_range_for(date)
      booked_scope = professional.appointments.scheduled.overlapping(daily_range.fetch(:starts_at), daily_range.fetch(:ends_at))
      booked_scope = booked_scope.where.not(id: excluded_appointment.id) if excluded_appointment.present?
      booked_ranges = booked_scope.pluck(:scheduled_at, :ends_at)
      blocked_ranges = professional.professional_time_offs.overlapping(daily_range.fetch(:starts_at), daily_range.fetch(:ends_at)).pluck(:starts_at, :ends_at)
      grouped_slots = { morning: [], afternoon: [], night: [] }

      schedule.slot_starts_for(date).each do |current_start|
        next if current_start <= Time.current

        current_end = current_start + schedule.slot_duration

        if ranges_overlap?(current_start, current_end, booked_ranges) ||
           ranges_overlap?(current_start, current_end, blocked_ranges)
          next
        end

        grouped_slots[day_part_for(current_start)] << current_start.strftime("%H:%M")
      end

      grouped_slots
    end

    def ranges_overlap?(current_start, current_end, ranges)
      ranges.any? do |range_start, range_end|
        current_start < range_end && current_end > range_start
      end
    end

    def day_part_for(time)
      DAY_PARTS.find { |_key, hours| hours.cover?(time.hour) }&.first || :night
    end
  end
end
