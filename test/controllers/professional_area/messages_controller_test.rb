require "test_helper"

class ProfessionalArea::MessagesControllerTest < ActionDispatch::IntegrationTest
  test "requires login for professional messages" do
    get professional_messages_url

    assert_redirected_to new_user_session_url
  end

  test "shows professional messages inbox" do
    sign_in users(:professional_user)

    get professional_messages_url

    assert_response :success
    assert_match "Mensagens", response.body
    assert_match "Camila Rocha", response.body
    assert_match "Paciente", response.body
  end

  test "shows empty state when professional has no conversations" do
    sign_in users(:professional_user_two)

    get professional_messages_url

    assert_response :success
    assert_match "Nenhuma conversa encontrada", response.body
  end

  test "renders professional conversation panel inside turbo frame" do
    sign_in users(:professional_user)

    get professional_messages_url(conversation_id: patients(:camila).id), headers: { "Turbo-Frame" => "messages_panel" }

    assert_response :success
    assert_match "Camila Rocha", response.body
    assert_match "Digite a Mensagem", response.body
    assert_no_match "Pesquise mensagens", response.body
  end
end
