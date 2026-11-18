# == Schema Information
#
# Table name: appointments
#
#  id              :bigint           not null, primary key
#  cancelled_at    :datetime
#  ends_at         :datetime         not null
#  scheduled_at    :datetime         not null
#  session_mode    :integer          default("video_call"), not null
#  status          :integer          default("pending_acceptance"), not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  patient_id      :bigint           not null
#  professional_id :bigint           not null
#
# Indexes
#
#  index_appointments_on_patient_id                        (patient_id)
#  index_appointments_on_patient_id_and_scheduled_at       (patient_id,scheduled_at)
#  index_appointments_on_professional_id                   (professional_id)
#  index_appointments_on_professional_id_and_scheduled_at  (professional_id,scheduled_at) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (patient_id => patients.id)
#  fk_rails_...  (professional_id => professionals.id)
#
require "test_helper"

class AppointmentTest < ActiveSupport::TestCase
  test "is valid with fixture data" do
    assert appointments(:camila_juliana).valid?
  end

  test "allows pending acceptance status" do
    appointment = appointments(:camila_juliana)
    appointment.status = :pending_acceptance

    assert appointment.valid?
  end

  test "requires a future schedule" do
    appointment = Appointment.new(
      patient: patients(:camila),
      professional: professionals(:juliana),
      scheduled_at: 1.hour.ago,
      ends_at: 1.minute.ago,
      session_mode: :video_call,
      status: :scheduled
    )

    assert_not appointment.valid?
    assert_includes appointment.errors[:scheduled_at], "deve ser no futuro"
  end

  test "does not allow two appointments for the same professional at the same time" do
    duplicated_appointment = Appointment.new(
      patient: patients(:rafael),
      professional: appointments(:camila_juliana).professional,
      scheduled_at: appointments(:camila_juliana).scheduled_at,
      ends_at: appointments(:camila_juliana).ends_at,
      session_mode: :phone_call,
      status: :scheduled
    )

    assert_not duplicated_appointment.valid?
    assert_includes duplicated_appointment.errors[:scheduled_at], "conflita com outra consulta do profissional"
  end

  test "does not allow conflict with pending appointment" do
    existing = appointments(:camila_juliana)
    existing.update!(status: :pending_acceptance)
    duplicated_appointment = Appointment.new(
      patient: patients(:rafael),
      professional: existing.professional,
      scheduled_at: existing.scheduled_at,
      ends_at: existing.ends_at,
      session_mode: :phone_call,
      status: :scheduled
    )

    assert_not duplicated_appointment.valid?
    assert_includes duplicated_appointment.errors[:scheduled_at], "conflita com outra consulta do profissional"
  end

  test "does not allow overlapping appointments for the same professional" do
    appointment = Appointment.new(
      patient: patients(:rafael),
      professional: appointments(:camila_juliana).professional,
      scheduled_at: appointments(:camila_juliana).scheduled_at + 30.minutes,
      ends_at: appointments(:camila_juliana).ends_at + 30.minutes,
      session_mode: :video_call,
      status: :scheduled
    )

    assert_not appointment.valid?
    assert_includes appointment.errors[:scheduled_at], "conflita com outra consulta do profissional"
  end

  test "requires ends_at after scheduled_at" do
    starts_at = 2.days.from_now.change(hour: 9, min: 0, sec: 0)
    appointment = Appointment.new(
      patient: patients(:camila),
      professional: professionals(:juliana),
      scheduled_at: starts_at,
      ends_at: starts_at,
      session_mode: :video_call,
      status: :scheduled
    )

    assert_not appointment.valid?
    assert_includes appointment.errors[:ends_at], "deve ser maior que o horário inicial"
  end

  test "confirmed appointment becomes completed at its scheduled end" do
    appointment = appointments(:camila_juliana)

    travel_to(appointment.ends_at) do
      assert appointment.ended?
      assert appointment.historical?
      assert_equal "completed", appointment.display_status
      assert_includes Appointment.completed, appointment
      assert_not appointment.video_room_accessible?
    end
  end

  test "ongoing appointment stays scheduled until its end" do
    appointment = appointments(:camila_juliana)

    travel_to(appointment.ends_at - 1.second) do
      assert_not appointment.historical?
      assert_equal "scheduled", appointment.display_status
      assert_not_includes Appointment.completed, appointment
      assert appointment.video_room_accessible?
    end
  end

  test "cancelled appointment never becomes completed" do
    appointment = appointments(:camila_juliana)
    appointment.update!(status: :cancelled)

    travel_to(appointment.ends_at) do
      assert appointment.historical?
      assert_equal "cancelled", appointment.display_status
      assert_not_includes Appointment.completed, appointment
      assert_not appointment.video_room_accessible?
    end
  end

  test "unconfirmed appointment expires without counting as completed" do
    appointment = appointments(:camila_juliana)
    appointment.update!(status: :pending_acceptance)

    travel_to(appointment.ends_at) do
      assert appointment.historical?
      assert_equal "expired", appointment.display_status
      assert_not_includes Appointment.completed, appointment
      assert_not appointment.video_room_accessible?
    end
  end

  test "video room stays accessible for video appointments outside live window" do
    appointment = appointments(:camila_juliana)

    travel_to(appointment.scheduled_at - 1.day) do
      assert appointment.video_room_accessible?
    end
  end

  test "video room only accepts participants from the appointment" do
    appointment = appointments(:camila_juliana)

    assert appointment.video_room_participant?(users(:patient_user))
    assert appointment.video_room_participant?(users(:professional_user))
    assert_not appointment.video_room_participant?(users(:professional_user_two))
  end
end
