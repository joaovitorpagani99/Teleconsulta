# frozen_string_literal: true

class Ui::SearchInputComponent < ViewComponent::Base
  def initialize(name:, value: nil, placeholder:, label: I18n.t("ui.search.label"), input_id: nil,
                 leading_icon: "magnifying-glass", trailing_icon: nil,
                 submit_icon: nil, submit_label: I18n.t("ui.search.submit"), **options)
    @name = name
    @value = value
    @placeholder = placeholder
    @label = label
    @input_id = input_id.presence || name.to_s.parameterize(separator: "_")
    @leading_icon = leading_icon
    @trailing_icon = trailing_icon
    @submit_icon = submit_icon
    @submit_label = submit_label
    @options = options
  end

  private

  attr_reader :name, :value, :placeholder, :label, :input_id, :leading_icon, :trailing_icon, :submit_icon, :submit_label, :options

  def wrapper_classes
    "flex h-[56px] items-center gap-3 overflow-hidden rounded-full border border-[#E4EEF3] bg-white px-5 shadow-[0_12px_30px_rgba(39,92,124,0.08)] transition focus-within:border-[#66BFD2] focus-within:shadow-[0_18px_40px_rgba(39,92,124,0.12)]"
  end

  def input_classes
    "min-w-0 flex-1 border-0 bg-transparent px-0 py-0 font-[Inter] text-[17px] text-slate-700 placeholder:text-slate-500 focus:outline-none focus:ring-0"
  end
end
