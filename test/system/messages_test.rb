require "application_system_test_case"

class MessagesTest < ApplicationSystemTestCase
  COMPOSER = "textarea[name='message[body]']".freeze

  test "mensagem nova aparece para quem esta com a conversa aberta, sem apagar o rascunho" do
    conversation = conversations(:camila_juliana)

    using_session(:profissional) do
      login_as users(:professional_user)
      visit professional_messages_path(conversation_id: conversation.id)
      find(COMPOSER).fill_in(with: "rascunho que nao pode sumir")
    end

    using_session(:paciente) do
      login_as users(:patient_user)
      visit patient_messages_path(conversation_id: conversation.id, query: "Juliana")
      find(COMPOSER).fill_in(with: "Oi, doutora!")
      find(COMPOSER).send_keys(:enter)

      assert_text "Oi, doutora!"
      assert_equal "", find(COMPOSER).value, "o campo limpa depois de enviar"
      assert_includes page.current_url, "query=Juliana", "a busca continua ativa depois de enviar"
    end

    using_session(:profissional) do
      assert_text "Oi, doutora!"
      assert_equal "rascunho que nao pode sumir", find(COMPOSER).value
    end
  end

  test "envio recusado mostra o motivo e mantem o rascunho" do
    login_as users(:patient_user)
    visit patient_messages_path(conversation_id: conversations(:camila_juliana).id)

    find(COMPOSER).fill_in(with: "   ")
    find(COMPOSER).send_keys(:enter)

    assert_text "Nao foi possivel enviar: Mensagem não pode ficar em branco."
    assert_equal "   ", find(COMPOSER).value
  end
end
