require "test_helper"

module Appointments
  class CreateTest < ActiveSupport::TestCase
    include ActionMailer::TestHelper

    test "creates appointment when slot is available" do
      professional = professionals(:juliana)
      selected_date, selected_time = next_available_slot_for(professional)

      result = Create.call(
        patient: patients(:rafael),
        professional: professional,
        scheduled_at: Time.zone.parse("#{selected_date} #{selected_time}"),
        session_mode: "video_call"
      )

      assert result.success?
      assert result.appointment.persisted?
      assert_equal patients(:rafael), result.appointment.patient
      assert_equal professional, result.appointment.professional
      assert_equal result.appointment.scheduled_at + 60.minutes, result.appointment.ends_at
      assert result.appointment.status_pending_acceptance?
    end

    test "fails when professional does not work on the day" do
      date = next_sunday
      result = Create.call(
        patient: patients(:camila),
        professional: professionals(:juliana),
        scheduled_at: Time.zone.local(date.year, date.month, date.day, 9, 0, 0),
        session_mode: "video_call"
      )

      assert result.failure?
      assert_equal :schedule_not_available, result.error
    end

    test "fails during lunch break" do
      date = next_weekday_date(1)
      result = Create.call(
        patient: patients(:camila),
        professional: professionals(:juliana),
        scheduled_at: Time.zone.local(date.year, date.month, date.day, 12, 0, 0),
        session_mode: "video_call"
      )

      assert result.failure?
      assert_equal :during_lunch_break, result.error
    end

    test "fails when slot is blocked" do
      blocked_start = professional_time_offs(:juliana_blocked_slot).starts_at
      result = Create.call(
        patient: patients(:camila),
        professional: professionals(:juliana),
        scheduled_at: blocked_start,
        session_mode: "video_call"
      )

      assert result.failure?
      assert_equal :blocked_time, result.error
    end

    test "fails when slot overlaps another appointment" do
      result = Create.call(
        patient: patients(:rafael),
        professional: professionals(:juliana),
        scheduled_at: appointments(:camila_juliana).scheduled_at,
        session_mode: "video_call"
      )

      assert result.failure?
      assert_equal :slot_unavailable, result.error
    end

    test "creating emails the professional" do
      professional = professionals(:juliana)
      selected_date, selected_time = next_available_slot_for(professional)

      assert_enqueued_emails 1 do
        Create.call(
          patient: patients(:rafael),
          professional: professional,
          scheduled_at: Time.zone.parse("#{selected_date} #{selected_time}"),
          session_mode: "video_call"
        )
      end
    end


    test "fails when the patient already has another appointment at the same time" do
      selected_date, selected_time = next_available_slot_for(professionals(:juliana))
      scheduled_at = Time.zone.parse("#{selected_date} #{selected_time}")
      Create.call(patient: patients(:rafael), professional: professionals(:juliana), scheduled_at:, session_mode: "video_call")

      result = Create.call(patient: patients(:rafael), professional: professionals(:helena), scheduled_at:, session_mode: "video_call")

      assert result.failure?
      assert_equal :patient_busy, result.error
      assert_equal "Você já tem outra consulta nesse horário. Escolha outro.", Appointment.new.errors.generate_message(:base, result.error)
    end

    private

    def next_available_slot_for(professional)
      selected_date = professional.available_schedule_for_month(Date.current.beginning_of_month).keys.sort.first
      selected_time = professional.available_times_for(selected_date).values.flatten.first

      [ selected_date, selected_time ]
    end

    def next_sunday
      date = Date.current + 1.day
      date += 1.day until date.sunday?
      date
    end

    def next_weekday_date(target_wday)
      date = Date.current + 1.day
      date += 1.day until date.wday == target_wday
      date
    end
  end
end
