require "test_helper"

class ProfessionalArea::VideoRoomIceServersControllerTest < ActionDispatch::IntegrationTest
  test "professional obtains temporary ICE servers for own video appointment" do
    sign_in users(:professional_user)

    post professional_appointment_video_room_ice_servers_url(appointments(:camila_juliana))

    assert_response :success
    assert_equal "no-store", response.headers["Cache-Control"]
    assert_equal [ "ice_servers", "turn_available" ], response.parsed_body.keys.sort
    assert response.parsed_body["ice_servers"].present?
  end
end
