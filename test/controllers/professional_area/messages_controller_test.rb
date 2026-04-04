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

    get professional_messages_url(conversation_id: conversations(:camila_juliana).id), headers: { "Turbo-Frame" => "messages_panel" }

    assert_response :success
    assert_match "Camila Rocha", response.body
    assert_match "Digite a Mensagem", response.body
    assert_no_match "Pesquise mensagens", response.body
  end

  test "professional sends message" do
    sign_in users(:professional_user)

    assert_difference("Message.count", 1) do
      post professional_messages_url, params: {
        message: {
          conversation_id: conversations(:camila_juliana).id,
          body: "Mensagem enviada pela profissional."
        }
      }
    end

    assert_redirected_to professional_messages_url(conversation_id: conversations(:camila_juliana).id)
    assert_equal "Mensagem enviada.", flash[:notice]
    assert_equal "Mensagem enviada pela profissional.", Message.last.body
    assert_equal users(:professional_user), Message.last.sender
  end

  test "professional sends message with turbo stream" do
    sign_in users(:professional_user)

    assert_difference("Message.count", 1) do
      post professional_messages_url,
           params: {
             message: {
               conversation_id: conversations(:camila_juliana).id,
               body: "Mensagem turbo da profissional."
             }
           },
           headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end

    assert_response :success
    assert_equal "text/vnd.turbo-stream.html", response.media_type
    assert_match "message_composer", response.body
  end
end
