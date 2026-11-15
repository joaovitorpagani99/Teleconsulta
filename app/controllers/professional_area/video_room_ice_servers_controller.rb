module ProfessionalArea
  # Entrega ao navegador os servidores STUN/TURN usados para abrir a videochamada.
  class VideoRoomIceServersController < BaseController
    before_action :set_appointment

    def create
      return head :forbidden unless @appointment.video_room_accessible?

      response.headers["Cache-Control"] = "no-store"
      render json: VideoRooms::IceServers.call
    end

    private

    def set_appointment
      @appointment = current_user.professional.appointments.includes(patient: :user).find(params[:appointment_id])
      return if @appointment.session_mode_video_call?

      redirect_to professional_appointment_path(@appointment), alert: "A consulta precisa ser por video para abrir a sala."
    end
  end
end
