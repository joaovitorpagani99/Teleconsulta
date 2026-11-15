require "test_helper"

class PatientArea::DashboardControllerTest < ActionDispatch::IntegrationTest
  test "requires login" do
    get patient_root_url
    assert_redirected_to new_user_session_url
  end

  test "blocks professional" do
    sign_in users(:professional_user)

    get patient_root_url
    assert_redirected_to professional_root_url
    assert_equal "Voce nao tem permissao para acessar esta pagina.", flash[:alert]
  end

  test "lists upcoming appointments and counts completed sessions" do
    sign_in users(:patient_user)
    past_start = 2.weeks.ago.change(hour: 10)
    Appointment.new(patient: patients(:camila), professional: professionals(:juliana), status: :scheduled, scheduled_at: past_start, ends_at: past_start + 1.hour)
               .save!(validate: false)

    get patient_root_url

    assert_response :success
    assert_select "a[href='#{patient_appointment_path(appointments(:camila_juliana))}']", text: /Juliana Prado/
    assert_match "1 sessão", response.body
    assert_no_match "Autoestima", response.body
    assert_select "a[href='#']", 0
  end

  test "shows the goals the patient selected" do
    patients(:camila).update!(associated_conditions: "Autoestima, Ansiedade")
    sign_in users(:patient_user)

    get patient_root_url

    assert_match "Você selecionou o objetivo: Autoestima e Ansiedade.", response.body
    assert_match "Editar Perfil", response.body
  end

  test "asks the patient to choose goals when none is selected" do
    patients(:camila).update!(associated_conditions: "")
    sign_in users(:patient_user)

    get patient_root_url

    assert_match "Escolha seus objetivos em Editar Perfil", response.body
    assert_match "Nenhum objetivo selecionado ainda.", response.body
  end

  test "appointment card links to the professional profile and the conversation" do
    appointment = appointments(:camila_juliana)
    sign_in users(:patient_user)

    get patient_root_url

    conversation = Conversation.find_by!(patient: appointment.patient, professional: appointment.professional)
    assert_select "a[href='#{patient_professional_path(appointment.professional)}']", text: "Ver perfil"
    assert_select "a[href='#{patient_messages_path(conversation_id: conversation.id)}']", text: "Mensagem"
  end

  test "dashboard listens for appointment updates" do
    sign_in users(:patient_user)

    get patient_root_url

    assert_select "turbo-cable-stream-source", 1
    assert_select "meta[name='turbo-refresh-method'][content='morph']", 1
  end
end
