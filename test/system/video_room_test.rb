require "application_system_test_case"

class VideoRoomTest < ApplicationSystemTestCase
  CALL_WAIT = 20

  private_constant :CALL_WAIT

  setup do
    scheduled_at = 1.month.from_now.change(hour: 10, min: 0)
    @appointment = Appointment.create!(
      patient: patients(:camila),
      professional: professionals(:juliana),
      scheduled_at: scheduled_at,
      ends_at: scheduled_at + 1.hour,
      status: :scheduled
    )
  end

  test "patient and professional exchange video and chat without sending chat through the server" do
    enter_room(:patient, users(:patient_user)) { visit patient_appointment_video_room_path(@appointment) }
    enter_room(:professional, users(:professional_user)) { visit professional_appointment_video_room_path(@appointment) }

    send_call_chat(:patient, "segredo-da-consulta")

    using_session(:professional) do
      assert_selector "[data-video-room-target='remoteVideo']:not(.hidden)", wait: CALL_WAIT
      within("[data-video-room-target='chatMessages']") { assert_text "segredo-da-consulta" }
    end

    broadcasts = ActionCable.server.pubsub.broadcasts(VideoRoomChannel.broadcasting_for(@appointment))
    assert broadcasts.any?, "a sinalizacao passa pelo Action Cable"
    assert broadcasts.none? { |payload| payload.include?("segredo-da-consulta") }, "o chat nao pode passar pelo servidor"
  end

  test "patient switches devices and continues the connected call" do
    enter_room(:patient_phone, users(:patient_user)) { visit patient_appointment_video_room_path(@appointment) }
    enter_room(:professional, users(:professional_user)) { visit professional_appointment_video_room_path(@appointment) }
    using_session(:patient_phone) do
      assert_selector "[data-video-room-target='chatInput']:not([disabled])", wait: CALL_WAIT
    end

    enter_room(:patient_laptop, users(:patient_user)) { visit patient_appointment_video_room_path(@appointment) }

    using_session(:patient_phone) do
      assert_text "Voce entrou nesta consulta em outro dispositivo", wait: CALL_WAIT
      assert_selector "[data-video-room-target='chatInput'][disabled]"
    end

    send_call_chat(:patient_laptop, "agora pelo notebook")

    using_session(:professional) do
      within("[data-video-room-target='chatMessages']") { assert_text "agora pelo notebook" }
    end
  end

  private

  def enter_room(session_name, user)
    using_session(session_name) do
      login_as user
      yield
      assert_selector "[data-controller='video-room']"
    end
  end

  def send_call_chat(session_name, text)
    using_session(session_name) do
      input = find("[data-video-room-target='chatInput']:not([disabled])", wait: CALL_WAIT)
      input.fill_in(with: text)
      input.send_keys(:enter)
      within("[data-video-room-target='chatMessages']") { assert_text text }
    end
  end
end
