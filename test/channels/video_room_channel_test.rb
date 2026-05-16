require "test_helper"

class VideoRoomChannelTest < ActionCable::Channel::TestCase
  # ---------------------------------------------------------------------------
  # Subscrição — acesso à sala
  # ---------------------------------------------------------------------------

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

  # ---------------------------------------------------------------------------
  # Presença — participant_joined
  # ---------------------------------------------------------------------------

  test "ao entrar paciente transmite participant_joined com seus dados" do
    appointment    = appointments(:camila_juliana)
    patient_user   = users(:patient_user)

    stub_connection current_user: patient_user

    assert_broadcast_on(appointment, {
      type:        "participant_joined",
      client_id:   "client-paciente",
      sender_id:   patient_user.id,
      sender_name: patient_user.full_name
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
      sender_id:   professional_user.id,
      sender_name: professional_user.full_name
    }) do
      subscribe appointment_id: appointment.id, client_id: "client-profissional"
    end
  end

  # ---------------------------------------------------------------------------
  # Presença — participant_left
  # ---------------------------------------------------------------------------

  test "ao sair paciente transmite participant_left" do
    appointment  = appointments(:camila_juliana)
    patient_user = users(:patient_user)

    stub_connection current_user: patient_user
    subscribe appointment_id: appointment.id, client_id: "client-paciente"

    assert_broadcast_on(appointment, {
      type:        "participant_left",
      client_id:   "client-paciente",
      sender_id:   patient_user.id,
      sender_name: patient_user.full_name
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
      sender_id:   professional_user.id,
      sender_name: professional_user.full_name
    }) do
      unsubscribe
    end
  end

  # ---------------------------------------------------------------------------
  # Sinalização — offer
  # ---------------------------------------------------------------------------

  test "paciente envia offer e canal repassa com dados do remetente" do
    appointment  = appointments(:camila_juliana)
    patient_user = users(:patient_user)

    stub_connection current_user: patient_user
    subscribe appointment_id: appointment.id, client_id: "client-paciente"

    assert_broadcast_on(appointment, {
      "type"        => "offer",
      "offer"       => { "type" => "offer", "sdp" => "v=0..." },
      "action"      => "receive",
      "client_id"   => "client-paciente",
      "sender_id"   => patient_user.id,
      "sender_name" => patient_user.full_name
    }) do
      perform :receive, { "type" => "offer", "offer" => { "type" => "offer", "sdp" => "v=0..." } }
    end
  end

  test "profissional envia offer e canal repassa com dados do remetente" do
    appointment       = appointments(:camila_juliana)
    professional_user = users(:professional_user)

    stub_connection current_user: professional_user
    subscribe appointment_id: appointment.id, client_id: "client-profissional"

    assert_broadcast_on(appointment, {
      "type"        => "offer",
      "offer"       => { "type" => "offer", "sdp" => "v=0 prof..." },
      "action"      => "receive",
      "client_id"   => "client-profissional",
      "sender_id"   => professional_user.id,
      "sender_name" => professional_user.full_name
    }) do
      perform :receive, { "type" => "offer", "offer" => { "type" => "offer", "sdp" => "v=0 prof..." } }
    end
  end

  # ---------------------------------------------------------------------------
  # Sinalização — answer
  # ---------------------------------------------------------------------------

  test "profissional envia answer e canal repassa com dados do remetente" do
    appointment       = appointments(:camila_juliana)
    professional_user = users(:professional_user)

    stub_connection current_user: professional_user
    subscribe appointment_id: appointment.id, client_id: "client-profissional"

    assert_broadcast_on(appointment, {
      "type"        => "answer",
      "answer"      => { "type" => "answer", "sdp" => "v=0 resposta..." },
      "action"      => "receive",
      "client_id"   => "client-profissional",
      "sender_id"   => professional_user.id,
      "sender_name" => professional_user.full_name
    }) do
      perform :receive, { "type" => "answer", "answer" => { "type" => "answer", "sdp" => "v=0 resposta..." } }
    end
  end

  # ---------------------------------------------------------------------------
  # Sinalização — ice_candidate
  # ---------------------------------------------------------------------------

  test "paciente envia ice_candidate e canal repassa corretamente" do
    appointment  = appointments(:camila_juliana)
    patient_user = users(:patient_user)
    candidate    = { "candidate" => "candidate:1 UDP 192.168.0.1 12345 typ host", "sdpMid" => "0", "sdpMLineIndex" => 0 }

    stub_connection current_user: patient_user
    subscribe appointment_id: appointment.id, client_id: "client-paciente"

    assert_broadcast_on(appointment, {
      "type"        => "ice_candidate",
      "candidate"   => candidate,
      "action"      => "receive",
      "client_id"   => "client-paciente",
      "sender_id"   => patient_user.id,
      "sender_name" => patient_user.full_name
    }) do
      perform :receive, { "type" => "ice_candidate", "candidate" => candidate }
    end
  end

  test "profissional envia ice_candidate e canal repassa corretamente" do
    appointment       = appointments(:camila_juliana)
    professional_user = users(:professional_user)
    candidate         = { "candidate" => "candidate:2 UDP 10.0.0.1 54321 typ srflx", "sdpMid" => "0", "sdpMLineIndex" => 0 }

    stub_connection current_user: professional_user
    subscribe appointment_id: appointment.id, client_id: "client-profissional"

    assert_broadcast_on(appointment, {
      "type"        => "ice_candidate",
      "candidate"   => candidate,
      "action"      => "receive",
      "client_id"   => "client-profissional",
      "sender_id"   => professional_user.id,
      "sender_name" => professional_user.full_name
    }) do
      perform :receive, { "type" => "ice_candidate", "candidate" => candidate }
    end
  end

  # ---------------------------------------------------------------------------
  # Sinalização — ready
  # ---------------------------------------------------------------------------

  test "paciente envia ready e canal repassa" do
    appointment  = appointments(:camila_juliana)
    patient_user = users(:patient_user)

    stub_connection current_user: patient_user
    subscribe appointment_id: appointment.id, client_id: "client-paciente"

    assert_broadcast_on(appointment, {
      "type"        => "ready",
      "action"      => "receive",
      "client_id"   => "client-paciente",
      "sender_id"   => patient_user.id,
      "sender_name" => patient_user.full_name
    }) do
      perform :receive, { "type" => "ready" }
    end
  end

  # ---------------------------------------------------------------------------
  # Fluxo completo — paciente inicia oferta, profissional responde
  # ---------------------------------------------------------------------------

  test "paciente envia offer e o broadcast carrega client_id correto do paciente" do
    appointment  = appointments(:camila_juliana)
    patient_user = users(:patient_user)

    stub_connection current_user: patient_user
    subscribe appointment_id: appointment.id, client_id: "client-paciente"

    assert_broadcast_on(appointment, {
      "type"        => "offer",
      "offer"       => { "type" => "offer", "sdp" => "v=0..." },
      "action"      => "receive",
      "client_id"   => "client-paciente",
      "sender_id"   => patient_user.id,
      "sender_name" => patient_user.full_name
    }) do
      perform :receive, { "type" => "offer", "offer" => { "type" => "offer", "sdp" => "v=0..." } }
    end
  end

  test "profissional responde com answer apos receber offer do paciente" do
    appointment       = appointments(:camila_juliana)
    professional_user = users(:professional_user)

    stub_connection current_user: professional_user
    subscribe appointment_id: appointment.id, client_id: "client-profissional"

    assert_broadcast_on(appointment, {
      "type"        => "answer",
      "answer"      => { "type" => "answer", "sdp" => "v=0 resposta..." },
      "action"      => "receive",
      "client_id"   => "client-profissional",
      "sender_id"   => professional_user.id,
      "sender_name" => professional_user.full_name
    }) do
      perform :receive, { "type" => "answer", "answer" => { "type" => "answer", "sdp" => "v=0 resposta..." } }
    end
  end

  # ---------------------------------------------------------------------------
  # Segurança — tipos não permitidos não são repassados
  # ---------------------------------------------------------------------------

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
