require "test_helper"

class ContactOptionsTest < ActiveSupport::TestCase
  test "phone codes pair the country label with the dialing code" do
    assert_includes ContactOptions.phone_codes, [ "Brasil (+55)", "+55" ]
  end

  test "country names list the supported countries" do
    assert_includes ContactOptions.country_names, "Portugal"
  end

  test "patient rejects an unknown country" do
    patient = patients(:camila)
    patient.country = "Atlantida"

    assert_not patient.valid?
  end

  test "formatted phone is blank when there is no phone" do
    patient = patients(:camila)
    patient.phone = ""

    assert_nil patient.formatted_phone
  end
end
