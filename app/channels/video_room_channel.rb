class VideoRoomChannel < ApplicationCable::Channel
  def subscribed
    @appointment = Appointment.find(params[:appointment_id])
    reject unless @appointment.video_room_participant?(current_user)

    stream_for @appointment
    broadcast_presence("participant_joined")
  end

  def unsubscribed
    return unless @appointment&.video_room_participant?(current_user)

    broadcast_presence("participant_left")
  end

  def receive(data)
    return unless @appointment&.video_room_participant?(current_user)

    VideoRoomChannel.broadcast_to(@appointment, data.merge("sender_id" => current_user.id, "sender_name" => current_user.full_name))
  end

  private

  def broadcast_presence(type)
    VideoRoomChannel.broadcast_to(
      @appointment,
      {
        type:,
        sender_id: current_user.id,
        sender_name: current_user.full_name
      }
    )
  end
end
