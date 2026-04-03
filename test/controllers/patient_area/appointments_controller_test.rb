require "test_helper"

class PatientArea::AppointmentsControllerTest < ActionDispatch::IntegrationTest
  test "requires login for index" do
    get patient_appointments_url

    assert_redirected_to new_user_session_url
  end

  test "requires login for new" do
    get new_patient_professional_appointment_url(professionals(:juliana))

    assert_redirected_to new_user_session_url
  end

  test "blocks professional from patient appointment area" do
    sign_in users(:professional_user)

    get patient_appointments_url

    assert_redirected_to professional_root_url
    assert_equal "Esta area e exclusiva para pacientes.", flash[:alert]
  end

  test "shows scheduling screen for published professional" do
    sign_in users(:patient_user)

    professional = professionals(:juliana)
    selected_date, selected_time = next_available_slot_for(professional)

    get new_patient_professional_appointment_url(
      professional,
      params: {
        month: selected_date.strftime("%Y-%m"),
        date: selected_date.iso8601,
        time: selected_time
      }
    )

    assert_response :success
    assert_match "Escolha o tipo de sessao ideal", response.body
    assert_match "Selecione Data e Horario", response.body
    assert_match professional.full_name, response.body
    assert_match 'type="submit"', response.body
  end

  test "creates appointment for patient and redirects to appointments index" do
    sign_in users(:patient_user_two)

    professional = professionals(:juliana)
    selected_date, selected_time = next_available_slot_for(professional)

    assert_difference("Appointment.count", 1) do
      post patient_professional_appointment_url(professional), params: {
        appointment: {
          scheduled_at: Time.zone.parse("#{selected_date} #{selected_time}"),
          session_mode: "video_call"
        }
      }
    end

    assert_redirected_to patient_appointments_url
    assert_equal "Consulta agendada com sucesso.", flash[:notice]
  end

  test "does not create appointment when slot is blocked" do
    sign_in users(:patient_user_two)

    professional = professionals(:juliana)
    blocked_start = professional_time_offs(:juliana_blocked_slot).starts_at

    assert_no_difference("Appointment.count") do
      post patient_professional_appointment_url(professional), params: {
        appointment: {
          scheduled_at: blocked_start,
          session_mode: "video_call"
        }
      }
    end

    assert_response :unprocessable_entity
    assert_match "Esse horario esta indisponivel para o profissional.", response.body
  end

  test "lists patient appointments" do
    sign_in users(:patient_user)

    get patient_appointments_url

    assert_response :success
    assert_match professionals(:juliana).full_name, response.body
    assert_match "Minhas consultas", response.body
  end

  private

  def next_available_slot_for(professional)
    selected_date = professional.available_schedule_for_month(Date.current.beginning_of_month).keys.sort.first
    selected_time = professional.available_times_for(selected_date).values.flatten.first

    [ selected_date, selected_time ]
  end
end
