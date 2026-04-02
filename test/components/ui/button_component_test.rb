# frozen_string_literal: true

require "test_helper"

class Ui::ButtonComponentTest < ViewComponent::TestCase
  def test_component_renders_something_useful
    rendered = render_inline(Ui::ButtonComponent.new(label: "Salvar")).to_html
    assert_includes rendered, "Salvar"
  end

  def test_can_render_as_link
    rendered = render_inline(Ui::ButtonComponent.new(label: "Ir", href: "/destino")).to_html
    assert_includes rendered, "<a"
    assert_includes rendered, "/destino"
  end
end
