# frozen_string_literal: true

class Ui::CallControlButtonComponent < ViewComponent::Base
  def initialize(icon:, label:, variant: :neutral, pressed: false, data: {})
    @icon = icon
    @label = label
    @variant = variant
    @pressed = pressed
    @data = data
  end

  private

  attr_reader :icon, :label, :variant, :pressed, :data

  def classes
    base = "flex h-12 w-12 items-center justify-center rounded-full shadow-[0_12px_28px_rgba(15,23,42,0.18)] transition md:h-14 md:w-14"

    case variant
    when :danger
      "#{base} bg-[#FF2C2C] text-white hover:bg-[#e32626]"
    when :active
      "#{base} bg-white text-[#16364A] hover:bg-slate-100"
    else
      "#{base} bg-[#3C3124]/80 text-white backdrop-blur hover:bg-[#3C3124]"
    end
  end
end
