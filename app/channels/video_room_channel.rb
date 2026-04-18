class VideoRoomChannel < ApplicationCable::Channel
  ALLOWED_MESSAGE_TYPES = %w[offer answer ice_candidate ready].freeze

  def subscribed
    @appointment = Appointment.find_by(id: params[:appointment_id])
    @client_id = params[:client_id].presence || connection_identifier

    return reject unless @appointment&.video_room_participant?(current_user)

    stream_for @appointment
    broadcast_presence("participant_joined")
  end

  def unsubscribed
    return unless @appointment&.video_room_participant?(current_user)

    broadcast_presence("participant_left")
  end

  def receive(data)
    return unless @appointment&.video_room_participant?(current_user)
    return unless ALLOWED_MESSAGE_TYPES.include?(data["type"])

    VideoRoomChannel.broadcast_to(
      @appointment,
      data.merge(
        "client_id" => @client_id,
        "sender_id" => current_user.id,
        "sender_name" => current_user.full_name
      )
    )
  end

  private

  def broadcast_presence(type)
    VideoRoomChannel.broadcast_to(
      @appointment,
      {
        type: type,
        client_id: @client_id,
        sender_id: current_user.id,
        sender_name: current_user.full_name
      }
    )
  end

  def connection_identifier
    "#{connection.connection_identifier}-#{object_id}"
  end
end
