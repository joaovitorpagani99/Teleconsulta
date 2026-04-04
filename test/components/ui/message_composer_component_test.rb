# frozen_string_literal: true

require "test_helper"

class Ui::MessageComposerComponentTest < ViewComponent::TestCase
  def test_renders_message_form_with_actions
    render_inline(
      Ui::MessageComposerComponent.new(
        form_url: "/app/paciente/mensagens",
        conversation_id: 12,
        message: Message.new(body: "Oi")
      )
    )

    assert_selector("form[action='/app/paciente/mensagens']")
    assert_selector("input[name='message[conversation_id]'][value='12']", visible: false)
    assert_selector("input[name='message[body]'][value='Oi']")
    assert_selector("button[aria-label='Enviar']")
    assert_selector("button[aria-label='Anexar'][disabled]")
  end
end
