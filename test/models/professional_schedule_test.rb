# == Schema Information
#
# Table name: professional_schedules
#
#  id                     :bigint           not null, primary key
#  active                 :boolean          default(TRUE), not null
#  break_duration_minutes :integer          default(15), not null
#  ends_at                :time             not null
#  lunch_ends_at          :time
#  lunch_starts_at        :time
#  slot_duration_minutes  :integer          default(60), not null
#  starts_at              :time             not null
#  weekday                :integer          not null
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  professional_id        :bigint           not null
#
# Indexes
#
#  index_professional_schedules_on_professional_id              (professional_id)
#  index_professional_schedules_on_professional_id_and_weekday  (professional_id,weekday) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (professional_id => professionals.id)
#
require "test_helper"

class ProfessionalScheduleTest < ActiveSupport::TestCase
  test "fixture is valid" do
    assert professional_schedules(:juliana_monday).valid?
  end

  test "requires end time after start time" do
    schedule = ProfessionalSchedule.new(
      professional: professionals(:juliana),
      weekday: :monday,
      starts_at: "18:00",
      ends_at: "07:00",
      slot_duration_minutes: 60,
      break_duration_minutes: 15
    )

    assert_not schedule.valid?
    assert_includes schedule.errors[:ends_at], "deve ser maior que o horário inicial"
  end

  test "requires lunch interval inside working hours" do
    schedule = ProfessionalSchedule.new(
      professional: professionals(:helena),
      weekday: :saturday,
      starts_at: "07:00",
      ends_at: "18:00",
      lunch_starts_at: "18:30",
      lunch_ends_at: "19:30",
      slot_duration_minutes: 60,
      break_duration_minutes: 15
    )

    assert_not schedule.valid?
    assert_includes schedule.errors[:base], "o horário de almoço deve estar dentro do expediente"
  end

  test "builds slot starts honoring break and lunch" do
    schedule = professional_schedules(:juliana_monday)
    next_monday = appointments(:camila_juliana).scheduled_at.to_date

    slot_times = schedule.slot_starts_for(next_monday).map { |time| time.strftime("%H:%M") }

    assert_includes slot_times, "07:00"
    assert_includes slot_times, "08:15"
    assert_includes slot_times, "10:45"
    assert_not_includes slot_times, "12:00"
    assert_includes slot_times, "13:00"
  end

  test "keeps the clock time typed in the form after saving" do
    schedule = professionals(:marina).professional_schedules.create!(weekday: :sunday, starts_at: "09:00", ends_at: "11:00", slot_duration_minutes: 60, break_duration_minutes: 0)

    schedule.reload

    assert_equal "09:00", schedule.starts_at.strftime("%H:%M")
    assert_equal [ "09:00", "10:00" ], schedule.slot_starts_for(Date.new(2026, 11, 22)).map { |slot| slot.strftime("%H:%M") }
  end
end
