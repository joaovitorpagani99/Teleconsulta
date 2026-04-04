# frozen_string_literal: true

require "test_helper"

class Ui::MessageBubbleComponentTest < ViewComponent::TestCase
  def test_renders_outbound_message_bubble
    rendered = render_inline(
      Ui::MessageBubbleComponent.new(
        body: "Consigo seguir com esse horario.",
        timestamp: "03/04/2026 15:10",
        outbound: true
      )
    ).to_html

    assert_includes rendered, "Consigo seguir com esse horario."
    assert_includes rendered, "bg-[#4F7DF3]"
    assert_includes rendered, "03/04/2026 15:10"
  end
end
