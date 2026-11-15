class ProfessionalArea::VideoRoomIceServersController < ProfessionalArea::BaseController
  before_action :set_appointment

  def create
    authorize @appointment, :video_room?
    return head :forbidden unless @appointment.video_room_accessible?

    response.headers["Cache-Control"] = "no-store"
    render json: VideoRooms::IceServers.call
  end

  private

  def set_appointment
    @appointment = policy_scope(Appointment).includes(patient: :user).find(params[:appointment_id])
  end
end
