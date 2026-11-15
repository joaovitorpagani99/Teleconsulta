class ProfessionalArea::TechnicalIssuesController < ProfessionalArea::BaseController
  before_action :set_appointment

  def create
    authorize @appointment, :video_room?

    conversation = Conversation.find_or_create_by!(patient: @appointment.patient, professional: @appointment.professional)
    conversation.messages.create!(
      sender: current_user,
      body: t("appointments.technical_issue.message", scheduled_at: l(@appointment.scheduled_at, format: :long))
    )

    respond_to do |format|
      format.turbo_stream { render turbo_stream: turbo_stream.replace("technical_issue", partial: "shared/video_rooms/technical_issue_sent") }
      format.html { redirect_to professional_appointment_path(@appointment), notice: t("appointments.technical_issue.sent") }
    end
  end

  private

  def set_appointment
    @appointment = policy_scope(Appointment).includes(patient: :user).find(params[:appointment_id])
  end
end
