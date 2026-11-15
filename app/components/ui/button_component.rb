# frozen_string_literal: true

class Ui::ButtonComponent < ViewComponent::Base
  def initialize(label: nil, variant: :primary, size: :md, full_width: false, pill: false, href: nil, url: nil, method: :post, **options)
    @label = label
    @variant = variant
    @size = size
    @full_width = full_width
    @pill = pill
    @href = href
    @url = url
    @method = method
    @extra_class = options.delete(:class)
    @options = options
  end

  def classes
    base = "inline-flex items-center justify-center font-semibold transition duration-150 focus:outline-none focus-visible:ring-2 focus-visible:ring-[#1F66D8]/40"
    base = "#{base} w-full" if @full_width
    base = "#{base} #{@pill ? "rounded-[100px]" : "rounded-xl"}"
    base = "#{base} #{size_classes}"

    themed =
      case @variant
      when :primary
        "#{base} bg-[#5488FF] text-white hover:bg-[#3f76ff]"
      when :secondary
        "#{base} bg-white border border-slate-300 text-slate-700 hover:border-slate-400"
      when :success
        "#{base} bg-emerald-600 text-white hover:bg-emerald-700"
      when :danger
        "#{base} bg-rose-600 text-white hover:bg-rose-700"
      when :danger_soft
        "#{base} border border-rose-200 bg-rose-50 text-rose-700 hover:bg-rose-100"
      else
        base
      end

    [ themed, @extra_class ].reject(&:blank?).join(" ")
  end

  def submits_form?
    @url.present?
  end

  def tag_name
    @href.present? ? :a : :button
  end

  def tag_options
    opts = @options.dup

    if @href.present?
      opts[:href] = @href
    else
      opts[:type] ||= "button"
    end

    opts
  end

  private

  def size_classes
    case @size
    when :chip
      "h-[43.919px] px-[42px] py-[7px] text-[16px]"
    when :lg
      "h-14 px-6 text-[16px]"
    when :sm
      "h-10 px-4 text-sm"
    else
      "h-12 px-5 text-sm"
    end
  end
end
