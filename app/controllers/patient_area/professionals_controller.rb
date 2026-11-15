class PatientArea::ProfessionalsController < PatientArea::BaseController
  before_action :set_professional, only: :show

  def index
    @search = ProfessionalSearch.new(params[:q])
    @professionals = @search.results

    if request.format.turbo_stream? && @search.filtering?
      flash.now[:notice] = t("flash.professionals.filter_feedback", count: @professionals.size)
    end

    respond_to do |format|
      format.html
      format.turbo_stream
    end
  end

  def show
    @favorited = current_user.patient.favorites.exists?(professional: @professional)
  end

  private

  def set_professional
    @professional = policy_scope(Professional).find(params[:id])
  end
end
