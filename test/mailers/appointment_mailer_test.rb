require "test_helper"

class AppointmentMailerTest < ActionMailer::TestCase
  test "requested goes to the professional" do
    mail = AppointmentMailer.with(appointment: appointments(:camila_juliana)).requested

    assert_equal [ users(:professional_user).email ], mail.to
    assert_equal "Nova solicitação de consulta", mail.subject
    assert_match patients(:camila).full_name, mail.body.encoded
  end

  test "rescheduled goes to the professional" do
    mail = AppointmentMailer.with(appointment: appointments(:camila_juliana)).rescheduled

    assert_equal [ users(:professional_user).email ], mail.to
    assert_equal "Consulta reagendada", mail.subject
  end

  test "accepted goes to the patient" do
    mail = AppointmentMailer.with(appointment: appointments(:camila_juliana)).accepted

    assert_equal [ users(:patient_user).email ], mail.to
    assert_equal "Sua consulta foi confirmada", mail.subject
  end

  test "cancelled goes to the given recipient" do
    mail = AppointmentMailer.with(appointment: appointments(:camila_juliana), recipient: users(:patient_user)).cancelled

    assert_equal [ users(:patient_user).email ], mail.to
    assert_equal "Consulta cancelada", mail.subject
  end
end
