# frozen_string_literal: true

require "test_helper"

class Ui::SearchInputComponentTest < ViewComponent::TestCase
  def test_renders_search_input_with_icons
    render_inline(
      Ui::SearchInputComponent.new(
        name: :query,
        value: "ana",
        placeholder: "Encontre seu Psicólogo",
        trailing_icon: "arrow-up-right",
        submit_icon: "funnel"
      )
    )

    assert_selector("input[type='search'][name='query'][value='ana']")
    assert_selector("button[aria-label='Aplicar filtro']")
  end
end
