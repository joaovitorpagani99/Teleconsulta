require "test_helper"

class VideoRoomChannelTest < ActionCable::Channel::TestCase
  test "subscribes participant to appointment stream" do
    stub_connection current_user: users(:patient_user)

    subscribe appointment_id: appointments(:camila_juliana).id, client_id: "test-client"

    assert subscription.confirmed?
    assert_has_stream_for appointments(:camila_juliana)
  end

  test "rejects users outside the appointment" do
    stub_connection current_user: users(:professional_user_two)

    subscribe appointment_id: appointments(:camila_juliana).id, client_id: "test-client"

    assert subscription.rejected?
  end

  test "relays signaling payload with sender info" do
    stub_connection current_user: users(:patient_user)
    appointment = appointments(:camila_juliana)

    subscribe appointment_id: appointment.id, client_id: "test-client"

    assert_broadcast_on(
      appointment,
      {
        "type" => "offer",
        "offer" => { "type" => "offer", "sdp" => "fake" },
        "action" => "receive",
        "client_id" => "test-client",
        "sender_id" => users(:patient_user).id,
        "sender_name" => users(:patient_user).full_name
      }
    ) do
      perform :receive, { "type" => "offer", "offer" => { "type" => "offer", "sdp" => "fake" } }
    end
  end
end
