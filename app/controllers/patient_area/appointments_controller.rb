class PatientArea::AppointmentsController < PatientArea::BaseController
  before_action :set_professional, only: %i[new create]
  before_action :set_appointment, only: %i[show cancel]

  def index
    @appointments = policy_scope(Appointment).includes(:professional).ordered
    @active_tab = allowed_tabs.include?(params[:tab]) ? params[:tab] : "upcoming"
  end

  def show
    authorize @appointment
  end

  def new
    @availability = AppointmentAvailability.from_params(professional: @professional, params: params)
    @appointment = build_appointment
  end

  def create
    result = Appointments::Create.call(
      patient: current_user.patient,
      professional: @professional,
      scheduled_at: appointment_params[:scheduled_at],
      session_mode: appointment_params[:session_mode]
    )

    if result.success?
      redirect_to patient_appointments_path, notice: t("flash.appointments.requested")
    else
      @availability = AppointmentAvailability.from_params(
        professional: @professional,
        params: params,
        chosen_at: AppointmentAvailability.parse_datetime(appointment_params[:scheduled_at])
      )
      @appointment = result.appointment || build_appointment
      @appointment.errors.add(:base, result.error) if @appointment.errors.empty?
      render "patient_area/appointments/new", status: :unprocessable_entity
    end
  end

  def cancel
    authorize @appointment

    if @appointment.ended?
      return redirect_to patient_appointment_path(@appointment), alert: t("flash.appointments.ended")
    end

    result = Appointments::Cancel.call(appointment: @appointment, actor: current_user)

    if result.success?
      redirect_to patient_appointment_path(@appointment), notice: t("flash.appointments.cancelled")
    else
      redirect_to patient_appointment_path(@appointment), alert: t("flash.appointments.cancel_failed")
    end
  end

  private

  def set_professional
    @professional = policy_scope(Professional).find(params[:professional_id])
  end

  def set_appointment
    @appointment = policy_scope(Appointment).includes(:professional).find(params[:id])
  end

  def allowed_tabs
    %w[upcoming recurring history]
  end

  def build_appointment
    current_user.patient.appointments.new(
      professional: @professional,
      scheduled_at: @availability.scheduled_at,
      session_mode: params[:session_mode].presence || "video_call"
    )
  end

  def appointment_params
    params.require(:appointment).permit(:scheduled_at, :session_mode)
  end
end
