# frozen_string_literal: true

class Ui::ConversationListItemComponent < ViewComponent::Base
  def initialize(name:, meta:, preview:, href:, active: false, timestamp: nil, unread_count: 0, avatar_tone: "bg-[#DCE8FF] text-[#4F7DF3]")
    @name = name
    @meta = meta
    @preview = preview
    @href = href
    @active = active
    @timestamp = timestamp
    @unread_count = unread_count
    @avatar_tone = avatar_tone
  end

  private

  attr_reader :name, :meta, :preview, :href, :active, :timestamp, :unread_count, :avatar_tone

  def wrapper_classes
    base = "group flex items-start gap-3 rounded-[22px] px-4 py-3 transition"
    active ? "#{base} bg-[#EEF3FF] shadow-[0_12px_30px_rgba(79,125,243,0.12)]" : "#{base} hover:bg-slate-50"
  end

  def avatar_initials
    name.to_s.split.first.to_s.first&.upcase || "?"
  end
end
