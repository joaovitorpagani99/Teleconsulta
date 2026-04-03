module ProfessionalArea
  class AppointmentsController < BaseController
    before_action :set_appointment, only: %i[show accept cancel]

    def index
      @appointments = current_user.professional.appointments.includes(:patient).ordered
      @active_tab = allowed_tabs.include?(params[:tab]) ? params[:tab] : "upcoming"
    end

    def show
    end

    def accept
      result = Appointments::Accept.call(appointment: @appointment, actor: current_user)

      if result.success?
        redirect_to professional_appointment_path(@appointment), notice: "Consulta aceita com sucesso."
      else
        redirect_to professional_appointment_path(@appointment), alert: "Nao foi possivel aceitar a consulta."
      end
    end

    def cancel
      result = Appointments::Cancel.call(appointment: @appointment, actor: current_user)

      if result.success?
        redirect_to professional_appointment_path(@appointment), notice: "Consulta cancelada com sucesso."
      else
        redirect_to professional_appointment_path(@appointment), alert: "Nao foi possivel cancelar a consulta."
      end
    end

    private

    def allowed_tabs
      %w[upcoming recurring history]
    end

    def set_appointment
      @appointment = current_user.professional.appointments.includes(patient: :user).find(params[:id])
    end
  end
end
