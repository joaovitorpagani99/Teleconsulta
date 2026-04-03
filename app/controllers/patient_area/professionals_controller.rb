module PatientArea
  class ProfessionalsController < BaseController
    before_action :set_professional, only: :show

    def index
      @query = params[:query].to_s.strip
      @professionals = Professional.listed.search_by_term(@query).order(:full_name)
    end

    def show
    end

    private

    def set_professional
      @professional = Professional.where(published: true).find(params[:id])
    end
  end
end
