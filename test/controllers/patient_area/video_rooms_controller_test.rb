require "test_helper"

class PatientArea::VideoRoomsControllerTest < ActionDispatch::IntegrationTest
  test "patient can open video room in testing mode" do
    sign_in users(:patient_user)

    get patient_appointment_video_room_url(appointments(:camila_juliana), testing: true)

    assert_response :success
    assert_match "Consulta em andamento", response.body
    assert_match "Modo de teste liberado", response.body
    assert_match 'data-controller="video-room"', response.body
  end

  test "patient is redirected when room is not yet available without testing mode" do
    sign_in users(:patient_user)

    get patient_appointment_video_room_url(appointments(:camila_juliana))

    assert_redirected_to patient_appointment_url(appointments(:camila_juliana))
    assert_equal "A sala de video sera liberada perto do horario da consulta.", flash[:alert]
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
