class ProfessionalSearch
  DEFAULT_PRICE_CEILING = 30_000
  private_constant :DEFAULT_PRICE_CEILING

  def initialize(query, patient: nil)
    @query = query.presence || {}
    @patient = patient
    @ransack = Professional.listed.ransack(@query.except(:favorited))
  end

  def results
    @results ||= begin
      professionals = @ransack.result(distinct: true).order(:full_name)
      favorites_only? ? professionals.where(id: @patient.favorites.select(:professional_id)) : professionals
    end
  end

  def favorites_only?
    @patient.present? && @query[:favorited] == "1"
  end

  def filtering?
    @query.values.any?(&:present?)
  end

  def specialty_options
    Professional.listed.pluck(:specialties)
                .flat_map { |value| value.to_s.split(",") }
                .map(&:strip)
                .reject(&:blank?)
                .uniq
                .sort
  end

  def price_floor
    @price_floor ||= Professional.listed.minimum(:session_price_cents) || 0
  end

  def price_ceiling
    @price_ceiling ||= Professional.listed.maximum(:session_price_cents) || DEFAULT_PRICE_CEILING
  end

  def selected_min_price
    @query[:session_price_cents_gteq].presence&.to_i || price_floor
  end

  def selected_max_price
    @query[:session_price_cents_lteq].presence&.to_i || price_ceiling
  end
end
