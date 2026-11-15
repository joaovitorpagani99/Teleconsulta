require "test_helper"

class ProfessionalArea::VideoRoomsControllerTest < ActionDispatch::IntegrationTest
  test "professional can open video room in testing mode" do
    sign_in users(:professional_user)

    get professional_appointment_video_room_url(appointments(:camila_juliana), testing: true)

    assert_response :success
    assert_match "Consulta com", response.body
    assert_match patients(:camila).user.full_name, response.body
    assert_select "[data-video-room-ice-servers-url-value]", 1
  end

  test "professional can open room even before live window" do
    sign_in users(:professional_user)

    get professional_appointment_video_room_url(appointments(:camila_juliana))

    assert_response :success
    assert_match "Consulta com", response.body
  end

  test "professional cannot open room for phone consultation" do
    sign_in users(:professional_user)
    appointment = appointments(:camila_juliana)
    appointment.update!(session_mode: :phone_call)

    get professional_appointment_video_room_url(appointment, testing: true)

    assert_redirected_to professional_appointment_url(appointment)
    assert_equal "A consulta precisa ser por video para abrir a sala.", flash[:alert]
  end

  test "professional video room offers to report a problem" do
    appointment = appointments(:camila_juliana)
    sign_in users(:professional_user)

    get professional_appointment_video_room_url(appointment)

    assert_select "form[action='#{professional_appointment_video_room_technical_issue_path(appointment)}']", 1
  end
end
