# frozen_string_literal: true

class Ui::SidebarNavItemComponent < ViewComponent::Base
  def initialize(label:, href:, icon:, active: false, collapsed: false)
    @label = label
    @href = href
    @icon = icon
    @active = active
    @collapsed = collapsed
  end

  private

  attr_reader :label, :href, :icon, :active, :collapsed

  def item_classes
    base = "group flex items-center gap-3 rounded-xl px-3 py-3 text-sm font-medium transition"
    active_classes = "bg-[#1F66D8] text-white shadow-sm"
    inactive_classes = "text-slate-600 hover:bg-slate-50 hover:text-slate-900"

    [ base, active ? active_classes : inactive_classes ].join(" ")
  end

  def icon_classes
    active ? "h-5 w-5 text-white" : "h-5 w-5 text-slate-400 group-hover:text-slate-700"
  end

  def label_classes
    collapsed ? "hidden" : "block truncate"
  end

  def icon_name
    case icon.to_s
    when "dashboard"
      "squares-2x2"
    when "calendar"
      "calendar-days"
    when "users"
      "users"
    when "messages"
      "chat-bubble-left-right"
    when "profile"
      "user-circle"
    when "settings"
      "cog-6-tooth"
    when "stethoscope"
      "briefcase"
    else
      "ellipsis-horizontal-circle"
    end
  end
end
