require "test_helper"

class ProfessionalArea::AppointmentsControllerTest < ActionDispatch::IntegrationTest
  test "cannot accept an expired request" do
    sign_in users(:professional_user)
    appointment = appointments(:camila_juliana)
    appointment.update!(status: :pending_acceptance)

    travel_to(appointment.ends_at) do
      patch accept_professional_appointment_url(appointment)

      assert_redirected_to professional_appointment_url(appointment)
      assert_equal I18n.t("flash.appointments.ended"), flash[:alert]
      assert appointment.reload.status_pending_acceptance?
    end
  end

  test "completed appointment details have no room or modification actions" do
    sign_in users(:professional_user)
    appointment = appointments(:camila_juliana)

    travel_to(appointment.ends_at) do
      get professional_appointment_url(appointment)

      assert_response :success
      assert_match "Realizada", response.body
      assert_select "a[href='#{professional_appointment_video_room_path(appointment)}']", count: 0
      assert_select "form[action='#{cancel_professional_appointment_path(appointment)}']", count: 0
    end
  end

  test "cannot cancel a completed appointment" do
    sign_in users(:professional_user)
    appointment = appointments(:camila_juliana)

    travel_to(appointment.ends_at) do
      patch cancel_professional_appointment_url(appointment)

      assert_redirected_to professional_appointment_url(appointment)
      assert_equal I18n.t("flash.appointments.ended"), flash[:alert]
      assert appointment.reload.status_scheduled?
    end
  end

  test "completed appointments appear in history and leave upcoming sessions" do
    sign_in users(:professional_user)
    appointment = appointments(:camila_juliana)

    travel_to(appointment.ends_at) do
      get professional_appointments_url(tab: :history)

      assert_response :success
      assert_select "a[href='#{professional_appointment_path(appointment)}']", text: "Ver detalhes"
      assert_match "Realizada", response.body

      get professional_appointments_url

      assert_select "a[href='#{professional_appointment_path(appointment)}']", count: 0
    end
  end

  test "requires login for professional appointments index" do
    get professional_appointments_url

    assert_redirected_to new_user_session_url
  end

  test "blocks patient from professional appointments area" do
    sign_in users(:patient_user)

    get professional_appointments_url

    assert_redirected_to patient_root_url
    assert_equal "Voce nao tem permissao para acessar esta pagina.", flash[:alert]
  end

  test "lists professional appointments" do
    sign_in users(:professional_user)
    appointments(:camila_juliana).update!(status: :pending_acceptance)

    get professional_appointments_url

    assert_response :success
    assert_match "Consultas e solicitações", response.body
    assert_match "Proximas sessoes", response.body
    assert_match "Recorrencia", response.body
    assert_match "Historico", response.body
    assert_match patients(:camila).user.full_name, response.body
    assert_match "Aceitar consulta", response.body
    assert_match "Entrar na sala", response.body
    assert_no_match "Entrar agora para testar", response.body
  end

  test "shows recurring tab placeholder" do
    sign_in users(:professional_user)

    get professional_appointments_url(tab: :recurring)

    assert_response :success
    assert_match "Recorrencia de consultas", response.body
    assert_match "Planejado para depois", response.body
  end

  test "shows professional history tab" do
    sign_in users(:professional_user)

    appointment = appointments(:camila_juliana)
    appointment.update!(status: :cancelled, cancelled_at: Time.current)

    get professional_appointments_url(tab: :history)

    assert_response :success
    assert_match "Consultas encerradas e canceladas", response.body
    assert_match patients(:camila).user.full_name, response.body
  end

  test "shows professional appointment details" do
    sign_in users(:professional_user)
    appointment = appointments(:camila_juliana)
    appointment.update!(status: :pending_acceptance)

    get professional_appointment_url(appointment)

    assert_response :success
    assert_match patients(:camila).user.full_name, response.body
    assert_match "Aceitar consulta", response.body
    assert_match "Entrar na sala", response.body
    assert_no_match "Entrar agora para testar", response.body
  end

  test "professional accepts pending appointment" do
    sign_in users(:professional_user)
    appointment = appointments(:camila_juliana)
    appointment.update!(status: :pending_acceptance)

    patch accept_professional_appointment_url(appointment)

    assert_redirected_to professional_appointment_url(appointment)
    assert_equal "Consulta aceita com sucesso.", flash[:notice]
    assert appointment.reload.status_scheduled?
  end

  test "professional cancels pending appointment" do
    sign_in users(:professional_user)
    appointment = appointments(:camila_juliana)
    appointment.update!(status: :pending_acceptance)

    patch cancel_professional_appointment_url(appointment)

    assert_redirected_to professional_appointment_url(appointment)
    assert_equal "Consulta cancelada com sucesso.", flash[:notice]
    assert appointment.reload.status_cancelled?
  end
end
