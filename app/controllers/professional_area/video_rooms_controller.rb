class ProfessionalArea::VideoRoomsController < ProfessionalArea::BaseController
  before_action :set_appointment

  def show
    @testing_mode = ActiveModel::Type::Boolean.new.cast(params[:testing])

    unless @appointment.video_room_accessible?(force_testing: @testing_mode)
      redirect_to professional_appointment_path(@appointment), alert: t("flash.video_rooms.not_open_yet")
    end
  end

  private

  def set_appointment
    @appointment = current_user.professional.appointments.includes(patient: :user).find(params[:appointment_id])
    return if @appointment.session_mode_video_call?

    redirect_to professional_appointment_path(@appointment), alert: t("flash.video_rooms.video_only")
  end
end
