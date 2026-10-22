# frozen_string_literal: true

class Ui::ChatHeaderComponent < ViewComponent::Base
  def initialize(name:, subtitle:, badge_label:, avatar_tone: "bg-[#DCE8FF] text-[#4F7DF3]", video_room_href: nil)
    @name = name
    @subtitle = subtitle
    @badge_label = badge_label
    @avatar_tone = avatar_tone
    @video_room_href = video_room_href
  end

  private

  attr_reader :name, :subtitle, :badge_label, :avatar_tone, :video_room_href

  def avatar_initials
    name.to_s.split.first.to_s.first&.upcase || "?"
  end
end
