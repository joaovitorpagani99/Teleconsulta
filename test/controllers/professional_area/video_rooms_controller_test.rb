require "test_helper"

class ProfessionalArea::VideoRoomsControllerTest < ActionDispatch::IntegrationTest
  test "professional can open video room in testing mode" do
    sign_in users(:professional_user)

    get professional_appointment_video_room_url(appointments(:camila_juliana), testing: true)

    assert_response :success
    assert_match "Consulta em andamento", response.body
    assert_match patients(:camila).user.full_name, response.body
  end

  test "professional is redirected when room is not yet available without testing mode" do
    sign_in users(:professional_user)

    get professional_appointment_video_room_url(appointments(:camila_juliana))

    assert_redirected_to professional_appointment_url(appointments(:camila_juliana))
    assert_equal "A sala de video sera liberada perto do horario da consulta.", flash[:alert]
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
