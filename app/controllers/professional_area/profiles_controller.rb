class ProfessionalArea::ProfilesController < ProfessionalArea::BaseController
  before_action :set_profile

  def show
    @active_appointments = @professional.appointments.active.includes(patient: :user).ordered.limit(3)
    @patients = @professional.appointments.includes(patient: :user).map(&:patient).uniq.first(4)

    Conversation.ensure_for_appointments!(@professional.appointments.includes(:patient))
    @conversation_ids_by_patient = @professional.conversations.pluck(:patient_id, :id).to_h
  end

  def edit
  end

  def update
    if current_user.update(professional_profile_params)
      redirect_to professional_profile_path, notice: t("flash.profiles.updated")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_profile
    @professional = current_user.professional
    authorize @professional, :profile?
  end

  def professional_profile_params
    permitted = params.require(:user).permit(
      :full_name,
      :email,
      professional_attributes: %i[id phone_country_code phone bio location country crp gender session_price_cents photo instagram_url linkedin_url]
    )

    specialties = params.dig(:user, :professional_attributes, :specialties).to_s
    audiences = Array(params.dig(:user, :professional_attributes, :audiences)).reject(&:blank?).join(", ")

    permitted.to_h.deep_merge(
      professional_attributes: {
        id: @professional.id,
        full_name: params.dig(:user, :full_name),
        specialties: specialties,
        audiences: audiences
      }
    )
  end
end
