class PatientArea::ReschedulesController < PatientArea::BaseController
  before_action :set_appointment

  def new
    authorize @appointment, :reschedule?

    if @appointment.ended?
      return redirect_to patient_appointment_path(@appointment), alert: t("flash.appointments.ended")
    end

    if @appointment.status_cancelled?
      return redirect_to patient_appointment_path(@appointment), alert: t("flash.appointments.cannot_reschedule_cancelled")
    end

    @session_mode = params[:session_mode].presence || @appointment.session_mode
    @availability = AppointmentAvailability.from_params(
      professional: @appointment.professional,
      params: params,
      chosen_at: @appointment.scheduled_at,
      excluded_appointment: @appointment
    )
  end

  def create
    authorize @appointment, :reschedule?

    if @appointment.ended?
      return redirect_to patient_appointment_path(@appointment), alert: t("flash.appointments.ended")
    end

    if @appointment.status_cancelled?
      return redirect_to patient_appointment_path(@appointment), alert: t("flash.appointments.cannot_reschedule_cancelled")
    end

    result = Appointments::Reschedule.call(
      appointment: @appointment,
      scheduled_at: reschedule_params[:scheduled_at],
      session_mode: reschedule_params[:session_mode]
    )

    if result.success?
      redirect_to patient_appointment_path(@appointment), notice: t("flash.appointments.reschedule_requested")
    else
      @appointment.errors.add(:base, result.error) if @appointment.errors.empty?
      @session_mode = reschedule_params[:session_mode].presence || @appointment.session_mode
      @availability = AppointmentAvailability.from_params(
        professional: @appointment.professional,
        params: params,
        chosen_at: AppointmentAvailability.parse_datetime(reschedule_params[:scheduled_at]) || @appointment.scheduled_at,
        excluded_appointment: @appointment
      )
      render "patient_area/reschedules/new", status: :unprocessable_entity
    end
  end

  private

  def set_appointment
    @appointment = policy_scope(Appointment).includes(:professional).find(params[:appointment_id])
  end

  def reschedule_params
    params.require(:appointment).permit(:scheduled_at, :session_mode)
  end
end
