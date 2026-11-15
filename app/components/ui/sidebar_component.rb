# frozen_string_literal: true

class Ui::SidebarComponent < ViewComponent::Base
  renders_one :brand
  renders_one :footer

  def initialize(title:, items:, collapsed: false)
    @title = title
    @items = normalize_items(items)
    @collapsed = collapsed
  end

  private

  attr_reader :title, :items, :collapsed

  def container_classes
    base = "sticky top-0 hidden h-screen shrink-0 flex-col border-r border-slate-200 bg-white shadow-sm transition-all duration-300 lg:flex"
    collapsed ? "#{base} w-20" : "#{base} w-72"
  end

  def title_classes
    collapsed ? "hidden" : "block"
  end

  def normalize_items(items)
    items.map do |item|
      item.symbolize_keys
    end
  end

  def toggle_label
    collapsed ? I18n.t("ui.sidebar.expand") : I18n.t("ui.sidebar.collapse")
  end

  def toggle_icon
    collapsed ? "→" : "←"
  end
end
