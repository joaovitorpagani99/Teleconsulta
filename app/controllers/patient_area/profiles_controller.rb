module PatientArea
  class ProfilesController < BaseController
    before_action :set_profile

    def show
      @active_appointments = @patient.appointments.active.includes(:professional).ordered.limit(3)
      @psychologists = @patient.appointments.includes(:professional).map(&:professional).uniq.first(4)

      Conversation.ensure_for_appointments!(@patient.appointments.includes(:professional))
      @conversation_ids_by_professional = @patient.conversations.pluck(:professional_id, :id).to_h
    end

    def edit
    end

    def update
      if current_user.update(patient_profile_params)
        redirect_to patient_profile_path, notice: "Perfil atualizado com sucesso."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    private

    def set_profile
      @patient = current_user.patient
    end

    def patient_profile_params
      permitted = params.require(:user).permit(
        :full_name,
        :email,
        patient_attributes: %i[id phone bio location needs_specialized_care]
      )

      conditions = Array(params.dig(:user, :patient_attributes, :associated_conditions)).reject(&:blank?).join(", ")

      permitted.to_h.deep_merge(
        patient_attributes: {
          id: @patient.id,
          full_name: params.dig(:user, :full_name),
          associated_conditions: conditions
        }
      )
    end
  end
end
