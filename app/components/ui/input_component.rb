# frozen_string_literal: true

class Ui::InputComponent < ViewComponent::Base
  def initialize(label:, name:, placeholder: "", type: "text")
    @label = label
    @name = name
    @placeholder = placeholder
    @type = type
  end
end
