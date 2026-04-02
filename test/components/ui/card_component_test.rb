# frozen_string_literal: true

require "test_helper"

class Ui::CardComponentTest < ViewComponent::TestCase
  def test_renders_content
    rendered = render_inline(Ui::CardComponent.new) { "Conteudo" }.to_html
    assert_includes rendered, "Conteudo"
    assert_includes rendered, "rounded-[20px]"
  end
end
