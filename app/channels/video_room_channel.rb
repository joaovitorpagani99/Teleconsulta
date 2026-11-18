class VideoRoomChannel < ApplicationCable::Channel
  ALLOWED_MESSAGE_TYPES = %w[ready offer answer ice_candidate].freeze
  MESSAGE_ATTRIBUTES = {
    "ready" => %w[type],
    "offer" => %w[type description target_client_id],
    "answer" => %w[type description target_client_id],
    "ice_candidate" => %w[type candidate target_client_id]
  }.freeze
  MAX_SIGNAL_BYTES = 64.kilobytes

  def subscribed
    @appointment = Appointment.find_by(id: params[:appointment_id])
    @client_id = params[:client_id].to_s.first(128).presence || connection_identifier

    return reject unless participant? && @appointment.video_room_accessible?

    stream_for @appointment
    broadcast_presence("participant_joined")
  end

  def unsubscribed
    return unless participant?

    broadcast_presence("participant_left")
  end

  def receive(data)
    return unless participant?
    return unless ALLOWED_MESSAGE_TYPES.include?(data["type"])
    return if data.to_json.bytesize > MAX_SIGNAL_BYTES

    payload = data.slice(*MESSAGE_ATTRIBUTES.fetch(data["type"]))

    VideoRoomChannel.broadcast_to(
      @appointment,
      payload.merge(
        "client_id" => @client_id,
        "sender_id" => current_user.id
      )
    )
  end

  private

  def participant?
    @appointment.present? && AppointmentPolicy.new(current_user, @appointment).video_room?
  end

  def broadcast_presence(type)
    VideoRoomChannel.broadcast_to(
      @appointment,
      {
        type: type,
        client_id: @client_id,
        sender_id: current_user.id
      }
    )
  end

  def connection_identifier
    "#{connection.connection_identifier}-#{object_id}"
  end
end
