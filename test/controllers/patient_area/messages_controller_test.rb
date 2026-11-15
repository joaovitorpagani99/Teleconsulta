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

  test "patient opening a conversation shows the chat and, on small screens, hides the list" do
    sign_in users(:patient_user)

    get patient_messages_url(conversation_id: conversations(:camila_helena).id)

    assert_response :success
    assert_match "Dra. Helena Albuquerque", response.body
    assert_select "aside.hidden.md\\:flex", 1
    assert_select "##{ActionView::RecordIdentifier.dom_id(conversations(:camila_helena), :composer)}[data-turbo-permanent] textarea[name='message[body]']", 1
    assert_select "turbo-frame#messages_panel", 0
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
    assert_nil flash[:notice], "o chat nao deve mostrar aviso a cada mensagem"
    assert_equal "Mensagem enviada pela paciente.", Message.last.body
    assert_equal users(:patient_user), Message.last.sender
  end

  test "after sending, patient goes back to the same screen, keeping the search" do
    sign_in users(:patient_user)
    conversation = conversations(:camila_juliana)

    post patient_messages_url,
         params: { message: { conversation_id: conversation.id, body: "Oi" } },
         headers: { "Referer" => patient_messages_url(query: "Juliana", conversation_id: conversation.id) }

    assert_equal patient_messages_url(query: "Juliana", conversation_id: conversation.id), response.location
  end

  test "after sending without a referer, patient goes back to the conversation" do
    sign_in users(:patient_user)
    conversation = conversations(:camila_juliana)

    post patient_messages_url, params: { message: { conversation_id: conversation.id, body: "Oi" } }

    assert_equal patient_messages_url(conversation_id: conversation.id), response.location
  end

  test "after sending from another site, patient goes back to the conversation, not to that site" do
    sign_in users(:patient_user)
    conversation = conversations(:camila_juliana)

    post patient_messages_url,
         params: { message: { conversation_id: conversation.id, body: "Oi" } },
         headers: { "Referer" => "https://site-malicioso.example/phishing" }

    assert_equal patient_messages_url(conversation_id: conversation.id), response.location
  end

  test "patient sees why the message was rejected and keeps the draft" do
    sign_in users(:patient_user)
    params = { message: { conversation_id: conversations(:camila_juliana).id, body: "   " } }
    expected_alert = "Nao foi possivel enviar: Mensagem não pode ficar em branco."

    assert_no_difference("Message.count") do
      post patient_messages_url, params:, as: :turbo_stream
    end

    assert_response :unprocessable_entity
    assert_select "turbo-stream[action='update'][target='flash_messages'] template [data-controller='notification']", text: /#{expected_alert}/

    post patient_messages_url, params: params
    assert_redirected_to patient_messages_url(conversation_id: conversations(:camila_juliana).id)
    follow_redirect!
    assert_select "[data-controller='notification'] button[data-action='notification#hide']", 1
    assert_select "[data-controller='notification']", text: /#{expected_alert}/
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
