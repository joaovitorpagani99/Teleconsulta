require "test_helper"

class PatientArea::MessagesControllerTest < ActionDispatch::IntegrationTest
  test "requires login for patient messages" do
    get patient_messages_url

    assert_redirected_to new_user_session_url
  end

  test "shows patient messages inbox" do
    sign_in users(:patient_user)

    get patient_messages_url

    assert_response :success
    assert_match "Mensagens", response.body
    assert_match "Pesquise mensagens", response.body
    assert_match "Dra. Helena Albuquerque", response.body
    assert_match "Dra. Juliana Prado", response.body
  end

  test "filters patient conversations by query" do
    sign_in users(:patient_user)

    get patient_messages_url, params: { query: "Helena" }

    assert_response :success
    assert_match "Dra. Helena Albuquerque", response.body
    assert_no_match "Dr. Lucas Ferraz", response.body
  end

  test "renders selected conversation panel inside turbo frame" do
    sign_in users(:patient_user)

    get patient_messages_url(conversation_id: professionals(:helena).id), headers: { "Turbo-Frame" => "messages_panel" }

    assert_response :success
    assert_match "Dra. Helena Albuquerque", response.body
    assert_match "Digite a Mensagem", response.body
    assert_no_match "Pesquise mensagens", response.body
  end
end
