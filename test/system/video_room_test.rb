require "application_system_test_case"

class VideoRoomTest < ApplicationSystemTestCase
  # WebRTC entre dois Chromes leva alguns segundos para conectar.
  CALL_WAIT = 20

  setup { @appointment = appointments(:camila_juliana) }

  test "paciente e profissional se veem e conversam pelo chat da chamada sem passar pelo servidor" do
    enter_room(:paciente, users(:patient_user)) { visit patient_appointment_video_room_path(@appointment) }
    enter_room(:profissional, users(:professional_user)) { visit professional_appointment_video_room_path(@appointment) }

    send_call_chat(:paciente, "segredo-da-consulta")

    using_session(:profissional) do
      assert_selector "[data-video-room-target='remoteVideo']:not(.hidden)", wait: CALL_WAIT
      within("[data-video-room-target='chatMessages']") { assert_text "segredo-da-consulta" }
    end

    broadcasts = ActionCable.server.pubsub.broadcasts(VideoRoomChannel.broadcasting_for(@appointment))
    assert broadcasts.any?, "a sinalizacao passa pelo Action Cable"
    assert broadcasts.none? { |payload| payload.include?("segredo-da-consulta") }, "o chat nao pode passar pelo servidor"
  end

  test "quando a paciente entra por outro aparelho, o anterior sai e a chamada segue no novo" do
    enter_room(:paciente_celular, users(:patient_user)) { visit patient_appointment_video_room_path(@appointment) }
    enter_room(:profissional, users(:professional_user)) { visit professional_appointment_video_room_path(@appointment) }
    enter_room(:paciente_notebook, users(:patient_user)) { visit patient_appointment_video_room_path(@appointment) }

    using_session(:paciente_celular) do
      assert_text "Voce entrou nesta consulta em outro dispositivo"
      assert_selector "[data-video-room-target='chatInput'][disabled]"
    end

    send_call_chat(:paciente_notebook, "agora pelo notebook")

    using_session(:profissional) do
      within("[data-video-room-target='chatMessages']") { assert_text "agora pelo notebook" }
    end
  end

  private

  # Entra na sala e espera a chamada conectar: o chat so abre quando o canal de
  # dados do WebRTC esta aberto.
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
