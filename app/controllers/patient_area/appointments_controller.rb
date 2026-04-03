module PatientArea
  class AppointmentsController < BaseController
    before_action :set_professional, only: %i[new create]
    before_action :set_availability, only: %i[new create]

    def index
      @appointments = current_user.patient.appointments.includes(:professional).ordered
    end

    def new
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
        redirect_to patient_appointments_path, notice: "Consulta agendada com sucesso."
      else
        @appointment = result.appointment || build_appointment
        Array(result.errors).each { |error| @appointment.errors.add(:base, error) } if @appointment.errors.empty?
        render :new, status: :unprocessable_entity
      end
    end

    private

    def set_professional
      @professional = Professional.listed.find(params[:professional_id])
    end

    def set_availability
      @availability = AppointmentAvailability.new(
        professional: @professional,
        month: parse_month(params[:month]) || Date.current.beginning_of_month,
        selected_date: params[:date],
        selected_time: params[:time]
      )
    end

    def parse_month(value)
      return if value.blank?

      Date.strptime(value, "%Y-%m")
    rescue ArgumentError
      nil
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
end
