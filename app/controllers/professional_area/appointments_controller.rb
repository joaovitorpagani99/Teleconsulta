class ProfessionalArea::AppointmentsController < ProfessionalArea::BaseController
  before_action :set_appointment, only: %i[show accept cancel]

  def index
    @appointments = policy_scope(Appointment).includes(:patient).ordered
    @active_tab = allowed_tabs.include?(params[:tab]) ? params[:tab] : "upcoming"
  end

  def show
    authorize @appointment
  end

  def accept
    authorize @appointment

    if @appointment.ended?
      return redirect_to professional_appointment_path(@appointment), alert: t("flash.appointments.ended")
    end

    result = Appointments::Accept.call(appointment: @appointment, actor: current_user)

    if result.success?
      redirect_back_or_to professional_appointment_path(@appointment), notice: t("flash.appointments.accepted")
    else
      redirect_to professional_appointment_path(@appointment), alert: t("flash.appointments.accept_failed")
    end
  end

  def cancel
    authorize @appointment

    if @appointment.ended?
      return redirect_to professional_appointment_path(@appointment), alert: t("flash.appointments.ended")
    end

    result = Appointments::Cancel.call(appointment: @appointment, actor: current_user)

    if result.success?
      redirect_back_or_to professional_appointment_path(@appointment), notice: t("flash.appointments.cancelled")
    else
      redirect_to professional_appointment_path(@appointment), alert: t("flash.appointments.cancel_failed")
    end
  end

  private

  def allowed_tabs
    %w[upcoming recurring history]
  end

  def set_appointment
    @appointment = policy_scope(Appointment).includes(patient: :user).find(params[:id])
  end
end
