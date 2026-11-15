# frozen_string_literal: true

class Ui::ConfirmDialogComponent < ViewComponent::Base
  def initialize(trigger_label:, title:, message:, confirm_label:, url:, compact: false)
    @trigger_label = trigger_label
    @title = title
    @message = message
    @confirm_label = confirm_label
    @url = url
    @compact = compact
  end

  private

  attr_reader :trigger_label, :title, :message, :confirm_label, :url, :compact

  def dom_id_for_title
    "confirm-dialog-#{url.parameterize}"
  end
end
