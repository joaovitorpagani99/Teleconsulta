# frozen_string_literal: true

class Ui::MessageBubbleComponent < ViewComponent::Base
  def initialize(body:, timestamp:, outbound: false)
    @body = body
    @timestamp = timestamp
    @outbound = outbound
  end

  private

  attr_reader :body, :timestamp, :outbound

  def container_classes
    outbound ? "ml-auto flex max-w-[460px] flex-col items-end" : "mr-auto flex max-w-[460px] flex-col items-start"
  end

  def bubble_classes
    base = "whitespace-pre-line break-words rounded-[20px] px-4 py-3 text-sm leading-6 shadow-[0_8px_24px_rgba(15,23,42,0.05)]"

    if outbound
      "#{base} rounded-br-md bg-[#4F7DF3] text-white"
    else
      "#{base} rounded-bl-md bg-slate-100 text-slate-700"
    end
  end

  def meta_classes
    outbound ? "mt-2 text-xs text-slate-400" : "mt-2 text-xs text-slate-400"
  end
end
