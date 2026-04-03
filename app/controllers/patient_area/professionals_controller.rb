module PatientArea
  class ProfessionalsController < BaseController
    before_action :set_professional, only: :show

    def index
      base_scope = Professional.listed
      @q = base_scope.ransack(params[:q])
      @professionals = @q.result(distinct: true).order(:full_name)
      @specialty_options = Professional.specialty_filter_options
      @gender_options = Professional.gender_options
      @audience_options = Professional::AUDIENCE_OPTIONS
      @price_floor = base_scope.minimum(:session_price_cents) || 0
      @price_ceiling = base_scope.maximum(:session_price_cents) || 30_000
      @selected_min_price = selected_price_value(:session_price_cents_gteq, @price_floor)
      @selected_max_price = selected_price_value(:session_price_cents_lteq, @price_ceiling)

      flash.now[:notice] = filter_feedback_message if request.format.turbo_stream? && filtering?

      respond_to do |format|
        format.html
        format.turbo_stream
      end
    end

    def show
    end

    private

    def set_professional
      @professional = Professional.where(published: true).find(params[:id])
    end

    def selected_price_value(key, fallback)
      params.dig(:q, key).presence&.to_i || fallback
    end

    def filtering?
      params[:q].present? && params[:q].values.any?(&:present?)
    end

    def filter_feedback_message
      return "Nenhum profissional encontrado com os filtros aplicados." if @professionals.empty?

      count = @professionals.size
      label = count == 1 ? "profissional encontrado" : "profissionais encontrados"
      "#{count} #{label} com os filtros aplicados."
    end
  end
end
