# frozen_string_literal: true

require "test_helper"

class Ui::ChatHeaderComponentTest < ViewComponent::TestCase
  def test_renders_name_subtitle_and_badge
    render_inline(
      Ui::ChatHeaderComponent.new(
        name: "Camila Rocha",
        subtitle: "Sao Paulo, SP",
        badge_label: "Paciente"
      )
    )

    assert_text "Camila Rocha"
    assert_text "Sao Paulo, SP"
    assert_text "Paciente"
  end

  def test_links_to_video_room_only_when_there_is_one
    render_inline(
      Ui::ChatHeaderComponent.new(name: "Camila", subtitle: "SP", badge_label: "Paciente", video_room_href: "/sala")
    )
    assert_selector("a[href='/sala']", text: "Sala de video")

    render_inline(Ui::ChatHeaderComponent.new(name: "Camila", subtitle: "SP", badge_label: "Paciente"))
    assert_no_selector("a", text: "Sala de video")
  end
end
