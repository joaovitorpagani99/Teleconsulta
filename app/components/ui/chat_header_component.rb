# frozen_string_literal: true

class Ui::ChatHeaderComponent < ViewComponent::Base
  def initialize(name:, subtitle:, badge_label:, avatar_tone: "bg-[#DCE8FF] text-[#4F7DF3]")
    @name = name
    @subtitle = subtitle
    @badge_label = badge_label
    @avatar_tone = avatar_tone
  end

  private

  attr_reader :name, :subtitle, :badge_label, :avatar_tone

  def avatar_initials
    name.to_s.split.first.to_s.first&.upcase || "?"
  end
end
