require "test_helper"

module Schedules
  class BuildAvailabilityTest < ActiveSupport::TestCase
    test "builds month availability grouped by day part" do
      result = BuildAvailability.call(professional: professionals(:juliana), month: Date.current.beginning_of_month)

      assert result.success?
      assert result.slots_by_date.present?
      assert result.slots_by_date.keys.all? { |date| date >= Date.current }
      assert result.slots_by_date.values.all? { |value| value.keys.sort == %i[afternoon morning night] }
    end

    test "removes lunch booked and blocked times" do
      result = BuildAvailability.call(professional: professionals(:juliana), month: Date.current.beginning_of_month)
      booked_date = appointments(:camila_juliana).scheduled_at.to_date
      blocked_date = professional_time_offs(:juliana_blocked_slot).starts_at.to_date

      assert_not_includes result.slots_by_date.fetch(booked_date).values.flatten, appointments(:camila_juliana).scheduled_at.strftime("%H:%M")
      assert_not_includes result.slots_by_date.fetch(blocked_date).values.flatten, professional_time_offs(:juliana_blocked_slot).starts_at.strftime("%H:%M")
      assert_not_includes result.slots_by_date.fetch(booked_date).values.flatten, "12:00"
    end

    test "keeps current appointment slot available when excluding appointment" do
      appointment = appointments(:camila_juliana)

      result = BuildAvailability.call(
        professional: appointment.professional,
        month: Date.current.beginning_of_month,
        excluded_appointment: appointment
      )

      assert result.success?
      assert_includes result.slots_by_date.fetch(appointment.scheduled_at.to_date).values.flatten, appointment.scheduled_at.strftime("%H:%M")
    end
  end
end
