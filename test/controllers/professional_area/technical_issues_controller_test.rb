require "test_helper"

class ProfessionalArea::TechnicalIssuesControllerTest < ActionDispatch::IntegrationTest
  test "reporting a technical problem posts it in the conversation" do
    appointment = appointments(:camila_juliana)
    sign_in users(:professional_user)

    post professional_appointment_video_room_technical_issue_url(appointment), as: :turbo_stream

    assert_response :success
    assert_match "Aviso enviado pelo chat de mensagens.", response.body
    message = Conversation.find_by!(patient: appointment.patient, professional: appointment.professional).messages.last
    assert_equal users(:professional_user), message.sender
    assert_match "problema técnico na sala de vídeo", message.body
  end

  test "cannot report a problem on someone else's appointment" do
    sign_in users(:professional_user_two)

    post professional_appointment_video_room_technical_issue_url(appointments(:camila_juliana)), as: :turbo_stream

    assert_response :not_found
  end
end
