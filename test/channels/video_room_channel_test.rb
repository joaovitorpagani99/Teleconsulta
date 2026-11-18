require "test_helper"

class VideoRoomChannelTest < ActionCable::Channel::TestCase
  def assert_signal_relayed(appointment, payload, expected, label)
    assert_broadcast_on(appointment, expected) do
      perform :receive, payload
    end
  rescue Minitest::Assertion => error
    raise Minitest::Assertion, "#{label}: #{error.message}"
  end

  test "rejects subscriptions after the appointment ends" do
    appointment = appointments(:camila_juliana)
    stub_connection current_user: users(:patient_user)

    travel_to(appointment.ends_at) do
      subscribe appointment_id: appointment.id

      assert subscription.rejected?
    end
  end

  test "rejects subscriptions for cancelled appointments" do
    appointment = appointments(:camila_juliana)
    appointment.update!(status: :cancelled)
    stub_connection current_user: users(:patient_user)

    subscribe appointment_id: appointment.id

    assert subscription.rejected?
  end

  test "paciente entra na stream da consulta" do
    stub_connection current_user: users(:patient_user)

    subscribe appointment_id: appointments(:camila_juliana).id, client_id: "client-paciente"

    assert subscription.confirmed?
    assert_has_stream_for appointments(:camila_juliana)
  end

  test "profissional entra na stream da consulta" do
    stub_connection current_user: users(:professional_user)

    subscribe appointment_id: appointments(:camila_juliana).id, client_id: "client-profissional"

    assert subscription.confirmed?
    assert_has_stream_for appointments(:camila_juliana)
  end

  test "usuario sem vinculo com a consulta e rejeitado" do
    stub_connection current_user: users(:professional_user_two)

    subscribe appointment_id: appointments(:camila_juliana).id, client_id: "client-intruso"

    assert subscription.rejected?
  end

  test "consulta inexistente rejeita a inscricao" do
    stub_connection current_user: users(:patient_user)

    subscribe appointment_id: 0, client_id: "client-qualquer"

    assert subscription.rejected?
  end

  test "ao entrar paciente transmite participant_joined com seus dados" do
    appointment    = appointments(:camila_juliana)
    patient_user   = users(:patient_user)

    stub_connection current_user: patient_user

    assert_broadcast_on(appointment, {
      type:        "participant_joined",
      client_id:   "client-paciente",
      sender_id:   patient_user.id
    }) do
      subscribe appointment_id: appointment.id, client_id: "client-paciente"
    end
  end

  test "ao entrar profissional transmite participant_joined com seus dados" do
    appointment       = appointments(:camila_juliana)
    professional_user = users(:professional_user)

    stub_connection current_user: professional_user

    assert_broadcast_on(appointment, {
      type:        "participant_joined",
      client_id:   "client-profissional",
      sender_id:   professional_user.id
    }) do
      subscribe appointment_id: appointment.id, client_id: "client-profissional"
    end
  end

  test "ao sair paciente transmite participant_left" do
    appointment  = appointments(:camila_juliana)
    patient_user = users(:patient_user)

    stub_connection current_user: patient_user
    subscribe appointment_id: appointment.id, client_id: "client-paciente"

    assert_broadcast_on(appointment, {
      type:        "participant_left",
      client_id:   "client-paciente",
      sender_id:   patient_user.id
    }) do
      unsubscribe
    end
  end

  test "ao sair profissional transmite participant_left" do
    appointment       = appointments(:camila_juliana)
    professional_user = users(:professional_user)

    stub_connection current_user: professional_user
    subscribe appointment_id: appointment.id, client_id: "client-profissional"

    assert_broadcast_on(appointment, {
      type:        "participant_left",
      client_id:   "client-profissional",
      sender_id:   professional_user.id
    }) do
      unsubscribe
    end
  end

  test "relays ready from the patient with the patient's data" do
    appointment = appointments(:camila_juliana)
    payload = { "type" => "ready" }
    stub_connection current_user: users(:patient_user)
    subscribe appointment_id: appointment.id, client_id: "client-paciente"

    assert_signal_relayed(
      appointment,
      payload,
      payload.merge("client_id" => "client-paciente", "sender_id" => users(:patient_user).id),
      "patient sending ready"
    )
  end

  test "relays offer from the patient with the patient's data" do
    appointment = appointments(:camila_juliana)
    payload = { "type" => "offer", "description" => { "type" => "offer", "sdp" => "v=0..." } }
    stub_connection current_user: users(:patient_user)
    subscribe appointment_id: appointment.id, client_id: "client-paciente"

    assert_signal_relayed(
      appointment,
      payload,
      payload.merge("client_id" => "client-paciente", "sender_id" => users(:patient_user).id),
      "patient sending offer"
    )
  end

  test "relays answer from the patient with the patient's data" do
    appointment = appointments(:camila_juliana)
    payload = { "type" => "answer", "description" => { "type" => "answer", "sdp" => "v=0 resposta..." } }
    stub_connection current_user: users(:patient_user)
    subscribe appointment_id: appointment.id, client_id: "client-paciente"

    assert_signal_relayed(
      appointment,
      payload,
      payload.merge("client_id" => "client-paciente", "sender_id" => users(:patient_user).id),
      "patient sending answer"
    )
  end

  test "relays ice_candidate from the patient with the patient's data" do
    appointment = appointments(:camila_juliana)
    payload = {
      "type" => "ice_candidate",
      "candidate" => { "candidate" => "candidate:1 UDP 192.168.0.1 12345 typ host", "sdpMid" => "0", "sdpMLineIndex" => 0 }
    }
    stub_connection current_user: users(:patient_user)
    subscribe appointment_id: appointment.id, client_id: "client-paciente"

    assert_signal_relayed(
      appointment,
      payload,
      payload.merge("client_id" => "client-paciente", "sender_id" => users(:patient_user).id),
      "patient sending ice_candidate"
    )
  end

  test "relays a signal from the professional with the professional's data" do
    appointment = appointments(:camila_juliana)
    payload = { "type" => "offer", "description" => { "type" => "offer", "sdp" => "v=0..." } }
    stub_connection current_user: users(:professional_user)
    subscribe appointment_id: appointment.id, client_id: "client-profissional"

    assert_signal_relayed(
      appointment,
      payload,
      payload.merge("client_id" => "client-profissional", "sender_id" => users(:professional_user).id),
      "professional sending offer"
    )
  end

  test "sinal direcionado preserva apenas o client_id de destino" do
    appointment = appointments(:camila_juliana)
    payload = {
      "type" => "offer",
      "description" => { "type" => "offer", "sdp" => "v=0..." },
      "target_client_id" => "client-profissional",
      "campo_inesperado" => "nao deve ser retransmitido"
    }
    expected = payload.except("campo_inesperado").merge(
      "client_id" => "client-paciente",
      "sender_id" => users(:patient_user).id
    )

    stub_connection current_user: users(:patient_user)
    subscribe appointment_id: appointment.id, client_id: "client-paciente"

    assert_signal_relayed(appointment, payload, expected, "oferta direcionada")
  end

  test "payload de sinalizacao acima do limite nao gera broadcast" do
    appointment = appointments(:camila_juliana)

    stub_connection current_user: users(:patient_user)
    subscribe appointment_id: appointment.id, client_id: "client-paciente"

    assert_no_broadcasts(appointment) do
      perform :receive, {
        "type" => "offer",
        "description" => { "type" => "offer", "sdp" => "v=0 #{"x" * 70.kilobytes}" }
      }
    end
  end

  test "tipo de mensagem nao permitido nao gera broadcast" do
    appointment = appointments(:camila_juliana)

    stub_connection current_user: users(:patient_user)
    subscribe appointment_id: appointment.id, client_id: "client-paciente"

    assert_no_broadcasts(appointment) do
      perform :receive, { "type" => "hack_attempt", "payload" => "malicious" }
    end
  end

  test "tipo vazio nao gera broadcast" do
    appointment = appointments(:camila_juliana)

    stub_connection current_user: users(:patient_user)
    subscribe appointment_id: appointment.id, client_id: "client-paciente"

    assert_no_broadcasts(appointment) do
      perform :receive, { "type" => "" }
    end
  end

  test "usuario sem vinculo nao consegue se inscrever nem enviar mensagem" do
    appointment = appointments(:camila_juliana)

    stub_connection current_user: users(:professional_user_two)
    subscribe appointment_id: appointment.id, client_id: "client-intruso"

    assert subscription.rejected?
    assert_no_broadcasts(appointment)
  end
end
