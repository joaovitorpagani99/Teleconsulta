class PatientArea::VideoRoomIceServersController < PatientArea::BaseController
  before_action :set_appointment

  def create
    return head :forbidden unless @appointment.video_room_accessible?

    response.headers["Cache-Control"] = "no-store"
    render json: VideoRooms::IceServers.call
  end

  private

  def set_appointment
    @appointment = current_user.patient.appointments.includes(:professional).find(params[:appointment_id])
    return if @appointment.session_mode_video_call?

    redirect_to patient_appointment_path(@appointment), alert: t("flash.video_rooms.video_only")
  end
end
