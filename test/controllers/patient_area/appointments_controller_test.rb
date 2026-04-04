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
    assert_equal "Solicitacao de consulta enviada. Aguarde a confirmacao do profissional.", flash[:notice]
    assert Appointment.order(:id).last.status_pending_acceptance?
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
    assert_match "Proximas sessoes", response.body
    assert_match "Recorrencia", response.body
    assert_match "Historico", response.body
    assert_match professionals(:juliana).full_name, response.body
    assert_match "Minhas consultas", response.body
    assert_match patient_appointment_path(appointments(:camila_juliana)), response.body
    assert_match "Entrar agora para testar", response.body
  end

  test "shows patient recurring tab placeholder" do
    sign_in users(:patient_user)

    get patient_appointments_url(tab: :recurring)

    assert_response :success
    assert_match "Recorrencia de consultas", response.body
    assert_match "proxima iteracao", response.body
  end

  test "shows patient history tab" do
    sign_in users(:patient_user)

    appointment = appointments(:camila_juliana)
    appointment.update!(status: :cancelled, cancelled_at: Time.current)

    get patient_appointments_url(tab: :history)

    assert_response :success
    assert_match "Consultas canceladas", response.body
    assert_match appointment.professional.full_name, response.body
  end

  test "shows patient appointment details" do
    sign_in users(:patient_user)

    get patient_appointment_url(appointments(:camila_juliana))

    assert_response :success
    assert_match "Detalhes da consulta", response.body
    assert_match appointments(:camila_juliana).professional.full_name, response.body
    assert_match "Reagendar consulta", response.body
    assert_match "Cancelar consulta", response.body
    assert_match "Entrar agora para testar", response.body
  end

  test "shows pending acceptance message on patient appointment details" do
    sign_in users(:patient_user)

    appointment = appointments(:camila_juliana)
    appointment.update!(status: :pending_acceptance)

    get patient_appointment_url(appointment)

    assert_response :success
    assert_match "Aguardando confirmacao", response.body
    assert_match "depende da confirmacao do profissional", response.body
  end

  test "shows edit screen for scheduled appointment" do
    sign_in users(:patient_user)

    get edit_patient_appointment_url(appointments(:camila_juliana))

    assert_response :success
    assert_match "Salvar novo horario", response.body
    assert_match "Voltar para a consulta", response.body
  end

  test "reagends appointment and redirects to detail page" do
    sign_in users(:patient_user)

    appointment = appointments(:camila_juliana)
    selected_date, selected_time = next_available_slot_for(appointment.professional, excluded_appointment: appointment)
    new_scheduled_at = Time.zone.parse("#{selected_date} #{selected_time}")

    patch patient_appointment_url(appointment), params: {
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

  test "cancels appointment and redirects to detail page" do
    sign_in users(:patient_user)

    patch cancel_patient_appointment_url(appointments(:camila_juliana))

    assert_redirected_to patient_appointment_url(appointments(:camila_juliana))
    assert_equal "Consulta cancelada com sucesso.", flash[:notice]
    assert appointments(:camila_juliana).reload.status_cancelled?
  end

  test "keeps cancelled appointment visible in appointments index" do
    sign_in users(:patient_user)

    appointment = appointments(:camila_juliana)
    appointment.update!(status: :cancelled, cancelled_at: Time.current)

    get patient_appointments_url(tab: :history)

    assert_response :success
    assert_match "Consultas canceladas", response.body
    assert_match appointment.professional.full_name, response.body
    assert_match "Cancelada", response.body
  end

  test "does not allow editing cancelled appointment" do
    sign_in users(:patient_user)

    appointment = appointments(:camila_juliana)
    appointment.update!(status: :cancelled, cancelled_at: Time.current)

    get edit_patient_appointment_url(appointment)

    assert_redirected_to patient_appointment_url(appointment)
    assert_equal "Nao e possivel reagendar uma consulta cancelada.", flash[:alert]
  end

  private

  def next_available_slot_for(professional, excluded_appointment: nil)
    selected_date = professional.available_schedule_for_month(
      Date.current.beginning_of_month,
      excluded_appointment: excluded_appointment
    ).keys.sort.first
    selected_time = professional.available_times_for(
      selected_date,
      excluded_appointment: excluded_appointment
    ).values.flatten.first

    [ selected_date, selected_time ]
  end
end
