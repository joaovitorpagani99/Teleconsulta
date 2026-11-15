require "test_helper"

class ProfessionalArea::DashboardControllerTest < ActionDispatch::IntegrationTest
  test "requires login" do
    get professional_root_url
    assert_redirected_to new_user_session_url
  end

  test "blocks patient" do
    sign_in users(:patient_user)

    get professional_root_url
    assert_redirected_to patient_root_url
    assert_equal "Voce nao tem permissao para acessar esta pagina.", flash[:alert]
  end

  test "lists upcoming appointments with the patient name" do
    sign_in users(:professional_user)

    get professional_root_url

    assert_response :success
    assert_select "a[href='#{professional_appointment_path(appointments(:camila_juliana))}']", text: /Camila Rocha/
    assert_match "0 sessões", response.body
    assert_select "a[href='#']", 0
  end

  test "pending appointment card can be accepted and cancelled from the dashboard" do
    appointments(:camila_juliana).update!(status: :pending_acceptance)
    sign_in users(:professional_user)

    get professional_root_url

    assert_select "form[action='#{accept_professional_appointment_path(appointments(:camila_juliana))}']", 1
    assert_select "dialog form[action='#{cancel_professional_appointment_path(appointments(:camila_juliana))}']", 1
  end

  test "appointment card shows the unread messages of the patient" do
    appointment = appointments(:camila_juliana)
    conversation = Conversation.find_or_create_by!(patient: appointment.patient, professional: appointment.professional)
    conversation.messages.create!(sender: users(:patient_user), body: "Oi, tudo bem?")
    sign_in users(:professional_user)

    get professional_root_url

    assert_select "a[href='#{professional_messages_path(conversation_id: conversation.id)}']", text: "1 mensagem nova"
  end

  test "accepting from the dashboard comes back to the dashboard" do
    appointments(:camila_juliana).update!(status: :pending_acceptance)
    sign_in users(:professional_user)

    patch accept_professional_appointment_url(appointments(:camila_juliana)), headers: { "HTTP_REFERER" => professional_root_url }

    assert_redirected_to professional_root_url
    assert appointments(:camila_juliana).reload.status_scheduled?
  end
end
