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
  # Relay de mídia — media_chunk
  # ---------------------------------------------------------------------------

  test "participante autorizado envia media_chunk e canal repassa com dados do remetente" do
    appointment = appointments(:camila_juliana)

    cases = {
      "paciente"     => { user: users(:patient_user), client_id: "client-paciente" },
      "profissional" => { user: users(:professional_user), client_id: "client-profissional" }
    }

    cases.each do |label, data|
      stub_connection current_user: data[:user]
      subscribe appointment_id: appointment.id, client_id: data[:client_id]

      assert_broadcast_on(appointment, {
        "type"        => "media_chunk",
        "stream_id"   => "stream-abc",
        "seq"         => 1,
        "data"        => "base64payload==",
        "action"      => "receive",
        "client_id"   => data[:client_id],
        "sender_id"   => data[:user].id,
        "sender_name" => data[:user].full_name
      }) do
        perform :receive, { "type" => "media_chunk", "stream_id" => "stream-abc", "seq" => 1, "data" => "base64payload==" }
      end
    end
  end

  # ---------------------------------------------------------------------------
  # Segurança — sinalização WebRTC não é mais aceita
  # ---------------------------------------------------------------------------

  test "tipos de sinalizacao WebRTC (offer, answer, ice_candidate) nao geram broadcast" do
    appointment = appointments(:camila_juliana)

    stub_connection current_user: users(:patient_user)
    subscribe appointment_id: appointment.id, client_id: "client-paciente"

    %w[offer answer ice_candidate].each do |type|
      assert_no_broadcasts(appointment) do
        perform :receive, { "type" => type, "sdp" => "v=0..." }
      end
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
