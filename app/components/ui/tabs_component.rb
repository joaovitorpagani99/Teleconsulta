# frozen_string_literal: true

class Ui::TabsComponent < ViewComponent::Base
  def initialize(items:, full_width: false)
    @items = items.map { |item| item.symbolize_keys }
    @full_width = full_width
  end

  private

  attr_reader :items, :full_width

  def container_classes
    base = "inline-flex flex-wrap items-center gap-2 rounded-[24px] border border-slate-200 bg-white p-2 shadow-[0_16px_40px_rgba(15,23,42,0.05)]"
    full_width ? "#{base} w-full" : base
  end

  def item_classes(item)
    base = "inline-flex items-center justify-center gap-2 rounded-[18px] px-4 py-2.5 text-sm font-semibold transition"

    if item[:active]
      "#{base} bg-[#16364A] text-white shadow-sm"
    else
      "#{base} text-slate-600 hover:bg-slate-50 hover:text-slate-900"
    end
  end
end
