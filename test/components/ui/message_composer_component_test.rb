# frozen_string_literal: true

require "test_helper"

class Ui::MessageComposerComponentTest < ViewComponent::TestCase
  def test_renders_message_form_with_only_working_actions
    render_inline(
      Ui::MessageComposerComponent.new(
        form_url: "/app/paciente/mensagens",
        conversation_id: 12
      )
    )

    assert_selector("form[action='/app/paciente/mensagens'][data-controller~='message-composer']")
    assert_selector("input[name='message[conversation_id]'][value='12']", visible: false)
    assert_selector("textarea[name='message[body]'][required][maxlength='#{Message::MAX_BODY_LENGTH}']")
    assert_selector("button[type='submit'][aria-label='Enviar']")
    assert_no_selector("button[disabled]")
  end
end
