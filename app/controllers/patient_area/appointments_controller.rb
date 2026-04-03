module PatientArea
  class AppointmentsController < BaseController
    before_action :set_professional, only: %i[new create]
    before_action :set_appointment, only: %i[show edit update cancel]
    before_action :set_professional_from_appointment, only: %i[edit update]
    before_action :set_availability, only: %i[new create edit update]
    before_action :ensure_reschedulable, only: %i[edit update]

    helper_method :appointment_scheduling_path,
                  :appointment_submission_path,
                  :appointment_submission_method,
                  :appointment_back_path,
                  :appointment_back_label,
                  :appointment_title,
                  :appointment_submit_label

    def index
      @appointments = current_user.patient.appointments.includes(:professional).ordered
      @active_tab = allowed_tabs.include?(params[:tab]) ? params[:tab] : "upcoming"
    end

    def show
    end

    def new
      @appointment = build_appointment
    end

    def edit
      render :new
    end

    def create
      result = Appointments::Create.call(
        patient: current_user.patient,
        professional: @professional,
        scheduled_at: appointment_params[:scheduled_at],
        session_mode: appointment_params[:session_mode]
      )

      if result.success?
        redirect_to patient_appointments_path, notice: "Solicitacao de consulta enviada. Aguarde a confirmacao do profissional."
      else
        @appointment = result.appointment || build_appointment
        Array(result.errors).each { |error| @appointment.errors.add(:base, error) } if @appointment.errors.empty?
        render :new, status: :unprocessable_entity
      end
    end

    def update
      result = Appointments::Reschedule.call(
        appointment: @appointment,
        scheduled_at: appointment_params[:scheduled_at],
        session_mode: appointment_params[:session_mode]
      )

      if result.success?
        redirect_to patient_appointment_path(@appointment), notice: "Solicitacao de reagendamento enviada. Aguarde a confirmacao do profissional."
      else
        Array(result.errors).each { |error| @appointment.errors.add(:base, error) } if @appointment.errors.empty?
        render :new, status: :unprocessable_entity
      end
    end

    def cancel
      result = Appointments::Cancel.call(appointment: @appointment, actor: current_user)

      if result.success?
        redirect_to patient_appointment_path(@appointment), notice: "Consulta cancelada com sucesso."
      else
        redirect_to patient_appointment_path(@appointment), alert: "Nao foi possivel cancelar a consulta."
      end
    end

    private

    def allowed_tabs
      %w[upcoming recurring history]
    end

    def set_professional
      @professional = Professional.listed.find(params[:professional_id])
    end

    def set_professional_from_appointment
      @professional = @appointment.professional
    end

    def set_appointment
      @appointment = current_user.patient.appointments.includes(:professional).find(params[:id])
    end

    def set_availability
      selected_datetime = submitted_scheduled_at || @appointment&.scheduled_at
      @availability = AppointmentAvailability.new(
        professional: @professional,
        month: parse_month(params[:month]) || selected_datetime&.to_date&.beginning_of_month || Date.current.beginning_of_month,
        selected_date: params[:date] || selected_datetime&.to_date,
        selected_time: params[:time] || selected_datetime&.strftime("%H:%M"),
        excluded_appointment: @appointment
      )
    end

    def parse_month(value)
      return if value.blank?

      Date.strptime(value, "%Y-%m")
    rescue ArgumentError
      nil
    end

    def parse_scheduled_at(value)
      return if value.blank?

      value.respond_to?(:in_time_zone) ? value.in_time_zone : Time.zone.parse(value.to_s)
    rescue ArgumentError, TypeError
      nil
    end

    def build_appointment
      current_user.patient.appointments.new(
        professional: @professional,
        scheduled_at: @availability.scheduled_at,
        session_mode: params[:session_mode].presence || "video_call"
      )
    end

    def ensure_reschedulable
      return unless @appointment.status_cancelled?

      redirect_to patient_appointment_path(@appointment), alert: "Nao e possivel reagendar uma consulta cancelada."
    end

    def appointment_params
      params.require(:appointment).permit(:scheduled_at, :session_mode)
    end

    def submitted_scheduled_at
      parse_scheduled_at(params.dig(:appointment, :scheduled_at))
    end

    def appointment_scheduling_path(overrides = {})
      params = {
        month: @availability.month.strftime("%Y-%m"),
        date: @availability.selected_date&.iso8601,
        time: @availability.selected_time,
        session_mode: @appointment.session_mode
      }.merge(overrides).compact

      if @appointment.persisted?
        edit_patient_appointment_path(@appointment, params)
      else
        new_patient_professional_appointment_path(@professional, params)
      end
    end

    def appointment_submission_path
      return patient_appointment_path(@appointment) if @appointment.persisted?

      patient_professional_appointment_path(@professional)
    end

    def appointment_submission_method
      @appointment.persisted? ? :patch : :post
    end

    def appointment_back_path
      return patient_appointment_path(@appointment) if @appointment.persisted?

      patient_professional_path(@professional)
    end

    def appointment_back_label
      @appointment.persisted? ? "Voltar para a consulta" : "Voltar para o perfil"
    end

    def appointment_title
      @appointment.persisted? ? "Reagendar consulta" : "Agendar consulta"
    end

    def appointment_submit_label
      @appointment.persisted? ? "Salvar novo horario" : "Proximo passo"
    end
  end
end
