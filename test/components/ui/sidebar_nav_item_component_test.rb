# frozen_string_literal: true

require "test_helper"

class Ui::SidebarNavItemComponentTest < ViewComponent::TestCase
  def test_component_renders_label_and_link
    render_inline(
      Ui::SidebarNavItemComponent.new(
        label: "Profissionais",
        href: "/app/paciente/professionals",
        icon: :users,
        active: false
      )
    )

    assert_link "Profissionais", href: "/app/paciente/professionals"
  end
end
