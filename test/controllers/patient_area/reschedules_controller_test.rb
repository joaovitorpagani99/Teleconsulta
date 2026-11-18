require "test_helper"

class PatientArea::ReschedulesControllerTest < ActionDispatch::IntegrationTest
  test "cannot open rescheduling for a completed appointment" do
    sign_in users(:patient_user)
    appointment = appointments(:camila_juliana)

    travel_to(appointment.ends_at) do
      get new_patient_appointment_reschedule_url(appointment)

      assert_redirected_to patient_appointment_url(appointment)
      assert_equal I18n.t("flash.appointments.ended"), flash[:alert]
    end
  end

  test "cannot reschedule a completed appointment" do
    sign_in users(:patient_user)
    appointment = appointments(:camila_juliana)
    original_time = appointment.scheduled_at

    travel_to(appointment.ends_at) do
      post patient_appointment_reschedule_url(appointment), params: {
        appointment: { scheduled_at: 7.days.from_now, session_mode: "video_call" }
      }

      assert_redirected_to patient_appointment_url(appointment)
      assert_equal I18n.t("flash.appointments.ended"), flash[:alert]
      assert_equal original_time, appointment.reload.scheduled_at
    end
  end

  test "requires login to reschedule" do
    get new_patient_appointment_reschedule_url(appointments(:camila_juliana))

    assert_redirected_to new_user_session_url
  end

  test "shows reschedule screen for scheduled appointment" do
    sign_in users(:patient_user)

    get new_patient_appointment_reschedule_url(appointments(:camila_juliana))

    assert_response :success
    assert_match "Salvar novo horario", response.body
    assert_match "Voltar para a consulta", response.body
  end

  test "marks the session type chosen in the url" do
    sign_in users(:patient_user)
    appointment = appointments(:camila_juliana)

    get new_patient_appointment_reschedule_url(appointment, session_mode: "phone_call")

    assert_response :success
    assert_select "a[href*='session_mode=phone_call'] span.bg-\\[\\#5488FF\\]", 1
  end

  test "reschedules appointment and redirects to detail page" do
    sign_in users(:patient_user)
    appointment = appointments(:camila_juliana)
    selected_date, selected_time = next_available_slot_for(appointment)
    new_scheduled_at = Time.zone.parse("#{selected_date} #{selected_time}")

    post patient_appointment_reschedule_url(appointment), params: {
      appointment: {
        scheduled_at: new_scheduled_at,
        session_mode: "phone_call"
      }
    }

    assert_redirected_to patient_appointment_url(appointment)
    assert_equal "Solicitacao de reagendamento enviada. Aguarde a confirmacao do profissional.", flash[:notice]
    appointment.reload
    assert_equal new_scheduled_at.to_i, appointment.scheduled_at.to_i
    assert appointment.session_mode_phone_call?
    assert appointment.status_pending_acceptance?
  end

  test "does not allow rescheduling a cancelled appointment" do
    sign_in users(:patient_user)
    appointment = appointments(:camila_juliana)
    appointment.update!(status: :cancelled, cancelled_at: Time.current)

    get new_patient_appointment_reschedule_url(appointment)

    assert_redirected_to patient_appointment_url(appointment)
    assert_equal "Nao e possivel reagendar uma consulta cancelada.", flash[:alert]
  end

  test "does not accept a reschedule for a cancelled appointment" do
    sign_in users(:patient_user)
    appointment = appointments(:camila_juliana)
    appointment.update!(status: :cancelled, cancelled_at: Time.current)

    post patient_appointment_reschedule_url(appointment), params: {
      appointment: { scheduled_at: appointment.scheduled_at + 1.day, session_mode: "video_call" }
    }

    assert_redirected_to patient_appointment_url(appointment)
    assert_equal "Nao e possivel reagendar uma consulta cancelada.", flash[:alert]
  end

  test "patient cannot reschedule another patient's appointment" do
    sign_in users(:patient_user_two)

    get new_patient_appointment_reschedule_url(appointments(:camila_juliana))

    assert_response :not_found
  end

  private

  def next_available_slot_for(appointment)
    professional = appointment.professional
    selected_date = professional.available_schedule_for_month(
      Date.current.beginning_of_month,
      excluded_appointment: appointment
    ).keys.sort.first
    selected_time = professional.available_times_for(selected_date, excluded_appointment: appointment).values.flatten.first

    [ selected_date, selected_time ]
  end
end
