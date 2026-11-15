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

  def test_submits_a_form_to_the_url_with_the_method
    render_inline(Ui::ButtonComponent.new(label: "Aceitar consulta", url: "/consultas/1/accept", method: :patch))

    assert_selector "form[action='/consultas/1/accept'] input[name='_method'][value='patch']", visible: :all
    assert_selector "form button[type='submit']", text: "Aceitar consulta"
  end

  def test_plain_button_does_not_submit
    render_inline(Ui::ButtonComponent.new(label: "Abrir"))

    assert_selector "button[type='button']", text: "Abrir"
    assert_no_selector "form"
  end
end
