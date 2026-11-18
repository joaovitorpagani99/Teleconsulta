require "test_helper"

class ProfessionalArea::VideoRoomsControllerTest < ActionDispatch::IntegrationTest
  test "cannot enter a completed room even with the old testing parameter" do
    sign_in users(:professional_user)
    appointment = appointments(:camila_juliana)

    travel_to(appointment.ends_at) do
      get professional_appointment_video_room_url(appointment, testing: true)

      assert_redirected_to professional_appointment_url(appointment)
      assert_equal I18n.t("flash.video_rooms.unavailable"), flash[:alert]
    end
  end

  test "cannot enter a cancelled room" do
    sign_in users(:professional_user)
    appointment = appointments(:camila_juliana)
    appointment.update!(status: :cancelled)

    get professional_appointment_video_room_url(appointment)

    assert_redirected_to professional_appointment_url(appointment)
  end

  test "professional can open video room before the scheduled time" do
    sign_in users(:professional_user)

    get professional_appointment_video_room_url(appointments(:camila_juliana))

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

    get professional_appointment_video_room_url(appointment)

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
