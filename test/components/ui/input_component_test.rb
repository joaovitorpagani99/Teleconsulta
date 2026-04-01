# frozen_string_literal: true

require "test_helper"

class Ui::InputComponentTest < ViewComponent::TestCase
  def test_component_renders_something_useful
    rendered = render_inline(Ui::InputComponent.new(label: "Email", name: "user[email]")).to_html
    assert_includes rendered, "user[email]"
  end
end
