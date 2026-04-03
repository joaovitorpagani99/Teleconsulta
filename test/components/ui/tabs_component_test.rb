# frozen_string_literal: true

require "test_helper"

class Ui::TabsComponentTest < ViewComponent::TestCase
  def test_renders_tabs_and_active_item
    render_inline(
      Ui::TabsComponent.new(
        items: [
          { label: "Pacientes", href: "/app/profissional/appointments?tab=patients", active: true, count: 3 },
          { label: "Recorrencia", href: "/app/profissional/appointments?tab=recurring", active: false }
        ]
      )
    )

    assert_link "Pacientes", href: "/app/profissional/appointments?tab=patients"
    assert_link "Recorrencia", href: "/app/profissional/appointments?tab=recurring"
    assert_text "3"
  end
end
