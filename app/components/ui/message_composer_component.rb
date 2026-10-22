# frozen_string_literal: true

class Ui::MessageComposerComponent < ViewComponent::Base
  def initialize(form_url:, conversation_id:, placeholder: "Digite a Mensagem")
    @form_url = form_url
    @conversation_id = conversation_id
    @placeholder = placeholder
  end

  private

  attr_reader :form_url, :conversation_id, :placeholder
end
