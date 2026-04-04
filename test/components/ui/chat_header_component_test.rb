# frozen_string_literal: true

require "test_helper"

class Ui::ChatHeaderComponentTest < ViewComponent::TestCase
  def test_renders_name_subtitle_and_badge
    render_inline(
      Ui::ChatHeaderComponent.new(
        name: "Camila Rocha",
        subtitle: "Sao Paulo, SP",
        badge_label: "Paciente"
      )
    )

    assert_text "Camila Rocha"
    assert_text "Sao Paulo, SP"
    assert_text "Paciente"
  end
end
