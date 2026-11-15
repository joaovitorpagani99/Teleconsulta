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

    assert_selector "[data-controller='dialog'] [data-action='click->dialog#open']", text: "Abrir"
    assert_selector "dialog[data-dialog-target='dialog'][aria-label='Filtros']", visible: :all
    assert_selector "dialog turbo-frame#filters-drawer", visible: :all
    assert_text :all, "Conteudo do drawer"
  end

  def test_component_opens_from_the_right
    render_inline(Ui::DrawerComponent.new(title: "Menu", frame_id: "drawer", side: :right)) { "Conteudo" }

    assert_selector "dialog[data-side='right'].ml-auto", visible: :all
  end

  def test_component_opens_from_the_left
    render_inline(Ui::DrawerComponent.new(title: "Menu", frame_id: "drawer", side: :left)) { "Conteudo" }

    assert_selector "dialog[data-side='left'].mr-auto", visible: :all
  end
end
