# frozen_string_literal: true

require "test_helper"

class Ui::CallControlButtonComponentTest < ViewComponent::TestCase
  def test_renders_danger_button
    render_inline(Ui::CallControlButtonComponent.new(icon: "phone-x-mark", label: "Sair", variant: :danger))

    assert_selector("button[aria-label='Sair'][title='Sair']")
    assert_selector("svg")
  end

  def test_marks_active_button_as_pressed
    rendered = render_inline(
      Ui::CallControlButtonComponent.new(icon: "microphone", label: "Microfone", variant: :active, pressed: true)
    ).to_html

    assert_includes rendered, 'aria-pressed="true"'
    assert_includes rendered, "bg-white"
  end
end
