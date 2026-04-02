# frozen_string_literal: true

class Ui::CardComponent < ViewComponent::Base
  def initialize(class_name: "", **options)
    extra_class = options.delete(:class)
    @class_name = [ class_name, extra_class ].reject(&:blank?).join(" ")
    @options = options
  end

  def classes
    base = "bg-white overflow-hidden rounded-[20px] shadow-[9px_9px_70px_0px_rgba(0,0,0,0.15)]"
    [ base, @class_name ].reject(&:blank?).join(" ")
  end
end
