# frozen_string_literal: true

class Ui::MessageComposerComponent < ViewComponent::Base
  def initialize(placeholder: "Digite a Mensagem")
    @placeholder = placeholder
  end

  private

  attr_reader :placeholder
end
