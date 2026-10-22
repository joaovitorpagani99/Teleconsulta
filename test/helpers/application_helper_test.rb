require "test_helper"

class ApplicationHelperTest < ActionView::TestCase
  test "greeting follows the time of day" do
    cases = {
      "06:00" => "Bom dia",
      "11:59" => "Bom dia",
      "12:00" => "Boa tarde",
      "17:59" => "Boa tarde",
      "18:00" => "Boa noite",
      "23:30" => "Boa noite"
    }

    cases.each do |clock, expected|
      assert_equal expected, greeting_for(Time.zone.parse("2026-10-21 #{clock}")), clock
    end
  end
end
