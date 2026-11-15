require "test_helper"

class PatientArea::VideoRoomIceServersControllerTest < ActionDispatch::IntegrationTest
  test "patient obtains temporary ICE servers for own video appointment" do
    sign_in users(:patient_user)

    post patient_appointment_video_room_ice_servers_url(appointments(:camila_juliana))

    assert_response :success
    assert_equal "no-store", response.headers["Cache-Control"]
    assert_equal [ "ice_servers", "turn_available" ], response.parsed_body.keys.sort
    assert response.parsed_body["ice_servers"].present?
  end

  test "patient cannot obtain ICE servers for another appointment" do
    sign_in users(:patient_user_two)

    post patient_appointment_video_room_ice_servers_url(appointments(:camila_juliana))

    assert_response :not_found
  end
end
