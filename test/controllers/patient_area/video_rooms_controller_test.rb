require "test_helper"

class PatientArea::VideoRoomsControllerTest < ActionDispatch::IntegrationTest
  test "patient can open video room in testing mode" do
    sign_in users(:patient_user)

    get patient_appointment_video_room_url(appointments(:camila_juliana), testing: true)

    assert_response :success
    assert_match "Consulta em andamento", response.body
    assert_match "Modo de teste liberado", response.body
    assert_match 'data-controller="video-room"', response.body
    assert_select "[data-video-room-ice-servers-url-value]", 1
    assert_select "[data-video-room-layer='background'].absolute.z-0", 1
    assert_select "[data-video-room-target='remoteVideo'].relative.z-10", 1
    assert_select "[data-video-room-target='remotePlaceholder'].relative.z-10", 1
    assert_select "[data-video-room-layer='local-preview'].absolute.z-20", 1
    assert_select "[data-video-room-layer='controls'].absolute.z-20", 1
  end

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

  test "patient can open room even before live window" do
    sign_in users(:patient_user)

    get patient_appointment_video_room_url(appointments(:camila_juliana))

    assert_response :success
    assert_match "Consulta em andamento", response.body
  end

  test "patient can open video room during live window" do
    sign_in users(:patient_user)
    appointment = appointments(:camila_juliana)

    travel_to(appointment.scheduled_at - 5.minutes) do
      get patient_appointment_video_room_url(appointment)
    end

    assert_response :success
    assert_match appointment.professional.full_name, response.body
  end

  test "patient cannot open room for phone consultation" do
    sign_in users(:patient_user)

    get patient_appointment_video_room_url(appointments(:camila_lucas), testing: true)

    assert_redirected_to patient_appointment_url(appointments(:camila_lucas))
    assert_equal "A consulta precisa ser por video para abrir a sala.", flash[:alert]
  end
end
