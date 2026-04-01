# frozen_string_literal: true

class Ui::ButtonComponent < ViewComponent::Base
  def initialize(label:, variant: :primary, **options)
    @label = label
    @variant = variant
    @options = options
  end

  def classes
    base = "w-full rounded-lg px-4 py-3 text-sm font-semibold transition"

    case @variant
    when :primary
      "#{base} bg-blue-600 text-white hover:bg-blue-700"
    when :secondary
      "#{base} bg-white border border-gray-300 text-gray-700"
    end
  end
end
