require "test_helper"

class PatientArea::VideoRoomsControllerTest < ActionDispatch::IntegrationTest
  test "cannot enter a completed room even with the old testing parameter" do
    sign_in users(:patient_user)
    appointment = appointments(:camila_juliana)

    travel_to(appointment.ends_at) do
      get patient_appointment_video_room_url(appointment, testing: true)

      assert_redirected_to patient_appointment_url(appointment)
      assert_equal I18n.t("flash.video_rooms.unavailable"), flash[:alert]
    end
  end

  test "cannot enter a cancelled room" do
    sign_in users(:patient_user)
    appointment = appointments(:camila_juliana)
    appointment.update!(status: :cancelled)

    get patient_appointment_video_room_url(appointment)

    assert_redirected_to patient_appointment_url(appointment)
  end

  test "patient can open video room before the scheduled time" do
    sign_in users(:patient_user)

    get patient_appointment_video_room_url(appointments(:camila_juliana))

    assert_response :success
    assert_match "Consulta com", response.body
    assert_match 'data-controller="video-room"', response.body
    assert_select "[data-video-room-ice-servers-url-value]", 1
    assert_select "[data-video-room-layer='background'].absolute.z-0", 1
    assert_select "[data-video-room-target='remoteVideo'].relative.z-10", 1
    assert_select "[data-video-room-target='remotePlaceholder'].relative.z-10", 1
    assert_select "[data-video-room-layer='local-preview'].absolute.z-20", 1
    assert_select "[data-video-room-layer='controls'].absolute.z-20", 1
  end

  test "patient video room shows working controls and an ephemeral chat" do
    sign_in users(:patient_user)

    get patient_appointment_video_room_url(appointments(:camila_juliana))

    assert_response :success
    assert_select "[data-video-room-layer='controls'] button", 4
    assert_select "[data-video-room-layer='controls'] button:not([data-action])", 0
    assert_select "form[data-action='submit->video-room#sendChat'] [data-video-room-target='chatInput']", 1
    assert_match "sem passar pelo servidor", response.body
    assert_select "[data-video-room-target='chatInput'][disabled]", 1, "o chat so abre com a chamada conectada"
    assert_select "[data-video-room-target='replacedNotice'].hidden a[href='#{patient_appointment_path(appointments(:camila_juliana))}']", 1
  end

  test "patient can open room even before live window" do
    sign_in users(:patient_user)

    get patient_appointment_video_room_url(appointments(:camila_juliana))

    assert_response :success
    assert_match "Consulta com", response.body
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

    get patient_appointment_video_room_url(appointments(:camila_lucas))

    assert_redirected_to patient_appointment_url(appointments(:camila_lucas))
    assert_equal "A consulta precisa ser por video para abrir a sala.", flash[:alert]
  end

  test "patient video room offers to report a problem and to cancel" do
    appointment = appointments(:camila_juliana)
    sign_in users(:patient_user)

    get patient_appointment_video_room_url(appointment)

    assert_select "form[action='#{patient_appointment_video_room_technical_issue_path(appointment)}']", 1
    assert_select "dialog form[action='#{cancel_patient_appointment_path(appointment)}']", 1
  end
end
