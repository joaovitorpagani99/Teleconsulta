class PatientArea::FavoritesController < PatientArea::BaseController
  before_action :set_professional

  def create
    favorite = current_user.patient.favorites.find_or_initialize_by(professional: @professional)
    authorize favorite
    favorite.save!

    redirect_back_or_to patient_professional_path(@professional), notice: t("flash.favorites.added")
  end

  def destroy
    favorite = current_user.patient.favorites.find_by!(professional: @professional)
    authorize favorite
    favorite.destroy!

    redirect_back_or_to patient_professional_path(@professional), notice: t("flash.favorites.removed")
  end

  private

  def set_professional
    @professional = policy_scope(Professional).find(params[:professional_id])
  end
end
