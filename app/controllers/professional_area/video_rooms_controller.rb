class ProfessionalArea::VideoRoomsController < ProfessionalArea::BaseController
  before_action :set_appointment

  def show
    authorize @appointment, :video_room?

    unless @appointment.session_mode_video_call?
      return redirect_to professional_appointment_path(@appointment), alert: t("flash.video_rooms.video_only")
    end

    unless @appointment.video_room_accessible?
      return redirect_to professional_appointment_path(@appointment), alert: t("flash.video_rooms.not_open_yet")
    end

    @testing_mode = ActiveModel::Type::Boolean.new.cast(params[:testing])
  end

  private

  def set_appointment
    @appointment = policy_scope(Appointment).includes(patient: :user).find(params[:appointment_id])
  end
end
