# frozen_string_literal: true

require "test_helper"

class Ui::MessageComposerComponentTest < ViewComponent::TestCase
  def test_renders_disabled_composer_with_placeholder
    render_inline(Ui::MessageComposerComponent.new)

    assert_selector("input[placeholder='Digite a Mensagem'][disabled]")
    assert_selector("button[aria-label='Enviar'][disabled]")
    assert_selector("button[aria-label='Anexar'][disabled]")
  end
end
