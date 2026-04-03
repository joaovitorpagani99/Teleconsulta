# frozen_string_literal: true

require "test_helper"

class Ui::SidebarComponentTest < ViewComponent::TestCase
  def test_component_renders_title_and_items
    render_inline(
      Ui::SidebarComponent.new(
        title: "Paciente",
        items: [
          { label: "Dashboard", href: "/app/paciente", icon: :dashboard, active: true }
        ]
      )
    )

    assert_text "Paciente"
    assert_link "Dashboard", href: "/app/paciente"
  end
end
