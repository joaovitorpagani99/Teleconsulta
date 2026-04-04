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
    assert_operator response.body.index("Dr. Lucas Ferraz"), :<, response.body.index("Dra. Helena Albuquerque")
    assert_operator response.body.index("Dra. Helena Albuquerque"), :<, response.body.index("Dra. Juliana Prado")
    assert_match "Claro. Ja reservei um espaco para te receber com calma.", response.body
    assert_match "bg-[#8AD07A]", response.body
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

    get patient_messages_url(conversation_id: conversations(:camila_helena).id), headers: { "Turbo-Frame" => "messages_panel" }

    assert_response :success
    assert_match "Dra. Helena Albuquerque", response.body
    assert_match "Digite a Mensagem", response.body
    assert_no_match "Pesquise mensagens", response.body
  end

  test "patient sends message" do
    sign_in users(:patient_user)

    assert_difference("Message.count", 1) do
      post patient_messages_url, params: {
        message: {
          conversation_id: conversations(:camila_juliana).id,
          body: "Mensagem enviada pela paciente."
        }
      }
    end

    assert_redirected_to patient_messages_url(conversation_id: conversations(:camila_juliana).id)
    assert_equal "Mensagem enviada.", flash[:notice]
    assert_equal "Mensagem enviada pela paciente.", Message.last.body
    assert_equal users(:patient_user), Message.last.sender
  end

  test "patient sends message with turbo stream" do
    sign_in users(:patient_user)

    assert_difference("Message.count", 1) do
      post patient_messages_url,
           params: {
             message: {
               conversation_id: conversations(:camila_juliana).id,
               body: "Mensagem turbo da paciente."
             }
           },
           headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end

    assert_response :success
    assert_equal "text/vnd.turbo-stream.html", response.media_type
    assert_match "message_composer", response.body
  end

  test "patient cannot send message to conversation outside scope" do
    sign_in users(:patient_user)

    post patient_messages_url, params: {
      message: {
        conversation_id: conversations(:rafael_thiago).id,
        body: "Nao deveria passar."
      }
    }

    assert_response :not_found
  end
end
