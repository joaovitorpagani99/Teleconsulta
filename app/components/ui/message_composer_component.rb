# frozen_string_literal: true

class Ui::MessageComposerComponent < ViewComponent::Base
  def initialize(form_url:, conversation_id:, placeholder: I18n.t("messages.composer.placeholder"))
    @form_url = form_url
    @conversation_id = conversation_id
    @placeholder = placeholder
  end

  private

  attr_reader :form_url, :conversation_id, :placeholder
end
