# frozen_string_literal: true

require "test_helper"

class Ui::ConversationListItemComponentTest < ViewComponent::TestCase
  def test_renders_conversation_preview_and_unread_count
    render_inline(
      Ui::ConversationListItemComponent.new(
        name: "Dra. Helena Albuquerque",
        meta: "CRP 06/778811",
        preview: "Sua sessao ficou confirmada para amanha.",
        href: "/app/paciente/mensagens?conversation_id=1",
        active: true,
        timestamp: "12m",
        unread_count: 1
      )
    )

    assert_link "Dra. Helena Albuquerque", href: "/app/paciente/mensagens?conversation_id=1"
    assert_text "CRP 06/778811"
    assert_text "12m"
    assert_text "1"
  end
end
