require "test_helper"

class ApplicationHelperTest < ActionView::TestCase
  test "greets good morning from 06:00 until 11:59" do
    assert_equal "Bom dia", greeting_for(Time.zone.parse("2026-10-21 06:00"))
    assert_equal "Bom dia", greeting_for(Time.zone.parse("2026-10-21 11:59"))
  end

  test "greets good afternoon from 12:00 until 17:59" do
    assert_equal "Boa tarde", greeting_for(Time.zone.parse("2026-10-21 12:00"))
    assert_equal "Boa tarde", greeting_for(Time.zone.parse("2026-10-21 17:59"))
  end

  test "greets good evening from 18:00 on" do
    assert_equal "Boa noite", greeting_for(Time.zone.parse("2026-10-21 18:00"))
    assert_equal "Boa noite", greeting_for(Time.zone.parse("2026-10-21 23:30"))
  end
end
