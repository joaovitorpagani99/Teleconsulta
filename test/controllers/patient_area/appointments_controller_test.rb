require "test_helper"

class PatientArea::AppointmentsControllerTest < ActionDispatch::IntegrationTest
  test "completed appointment details have no room or modification actions" do
    sign_in users(:patient_user)
    appointment = appointments(:camila_juliana)

    travel_to(appointment.ends_at) do
      get patient_appointment_url(appointment)

      assert_response :success
      assert_match "Realizada", response.body
      assert_select "a[href='#{patient_appointment_video_room_path(appointment)}']", count: 0
      assert_select "form[action='#{cancel_patient_appointment_path(appointment)}']", count: 0
    end
  end

  test "cannot cancel a completed appointment" do
    sign_in users(:patient_user)
    appointment = appointments(:camila_juliana)

    travel_to(appointment.ends_at) do
      patch cancel_patient_appointment_url(appointment)

      assert_redirected_to patient_appointment_url(appointment)
      assert_equal I18n.t("flash.appointments.ended"), flash[:alert]
      assert appointment.reload.status_scheduled?
    end
  end

  test "completed appointments appear in history and leave upcoming sessions" do
    sign_in users(:patient_user)
    appointment = appointments(:camila_juliana)

    travel_to(appointment.ends_at) do
      get patient_appointments_url(tab: :history)

      assert_response :success
      assert_select "a[href='#{patient_appointment_path(appointment)}']", text: "Ver detalhes"
      assert_match "Realizada", response.body

      get patient_appointments_url

      assert_select "a[href='#{patient_appointment_path(appointment)}']", count: 0
    end
  end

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
    assert_equal "Voce nao tem permissao para acessar esta pagina.", flash[:alert]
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
    assert_match "Esse horário está indisponível para o profissional.", response.body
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
    assert_match "Entrar na sala", response.body
    assert_no_match "Entrar agora para testar", response.body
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
    assert_match "Consultas encerradas e canceladas", response.body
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
    assert_match "Entrar na sala", response.body
    assert_no_match "Entrar agora para testar", response.body
  end

  test "shows pending acceptance message on patient appointment details" do
    sign_in users(:patient_user)

    appointment = appointments(:camila_juliana)
    appointment.update!(status: :pending_acceptance)

    get patient_appointment_url(appointment)

    assert_response :success
    assert_match "Aguardando confirmação", response.body
    assert_match "depende da confirmacao do profissional", response.body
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
    assert_match "Consultas encerradas e canceladas", response.body
    assert_match appointment.professional.full_name, response.body
    assert_match "Cancelada", response.body
  end

  private

  def next_available_slot_for(professional)
    selected_date = professional.available_schedule_for_month(Date.current.beginning_of_month).keys.sort.first
    selected_time = professional.available_times_for(selected_date).values.flatten.first

    [ selected_date, selected_time ]
  end
end
