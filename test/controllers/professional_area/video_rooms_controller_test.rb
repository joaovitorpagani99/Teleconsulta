require "test_helper"

class ProfessionalArea::VideoRoomsControllerTest < ActionDispatch::IntegrationTest
  test "professional can open video room in testing mode" do
    sign_in users(:professional_user)

    get professional_appointment_video_room_url(appointments(:camila_juliana), testing: true)

    assert_response :success
    assert_match "Consulta em andamento", response.body
    assert_match patients(:camila).user.full_name, response.body
    assert_select "[data-video-room-ice-servers-url-value]", 1
  end

  test "professional obtains temporary ICE servers for own video appointment" do
    sign_in users(:professional_user)

    post professional_appointment_video_room_ice_servers_url(appointments(:camila_juliana))

    assert_response :success
    assert_equal "no-store", response.headers["Cache-Control"]
    assert_equal [ "ice_servers", "turn_available" ], response.parsed_body.keys.sort
    assert response.parsed_body["ice_servers"].present?
  end

  test "professional can open room even before live window" do
    sign_in users(:professional_user)

    get professional_appointment_video_room_url(appointments(:camila_juliana))

    assert_response :success
    assert_match "Consulta em andamento", response.body
  end

  test "professional cannot open room for phone consultation" do
    sign_in users(:professional_user)
    appointment = appointments(:camila_juliana)
    appointment.update!(session_mode: :phone_call)

    get professional_appointment_video_room_url(appointment, testing: true)

    assert_redirected_to professional_appointment_url(appointment)
    assert_equal "A consulta precisa ser por video para abrir a sala.", flash[:alert]
  end
end
