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

  def test_component_keeps_sidebar_sticky
    rendered = render_inline(
      Ui::SidebarComponent.new(
        title: "Paciente",
        items: [
          { label: "Dashboard", href: "/app/paciente", icon: :dashboard, active: true }
        ]
      )
    ).to_html

    assert_includes rendered, "sticky top-0"
    assert_includes rendered, "w-72"
  end
end
