# frozen_string_literal: true

require "test_helper"

class Ui::DrawerComponentTest < ViewComponent::TestCase
  def test_component_renders_trigger_and_turbo_frame
    render_inline(Ui::DrawerComponent.new(title: "Filtros", frame_id: "filters-drawer")) do |component|
      component.with_trigger do
        "<button type=\"button\">Abrir</button>".html_safe
      end

      "Conteudo do drawer"
    end

    assert_text "Filtros"
    assert_text "Abrir"
    assert_selector "turbo-frame#filters-drawer"
    assert_text "Conteudo do drawer"
  end

  def test_component_supports_left_side
    render_inline(Ui::DrawerComponent.new(title: "Menu", frame_id: "left-drawer", side: :left)) do
      "Conteudo"
    end

    assert_selector "[data-drawer-side-value='left']"
    assert_selector ".left-0.-translate-x-full"
  end
end
