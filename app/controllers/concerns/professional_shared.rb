module ProfessionalShared
  extend ActiveSupport::Concern

  private

  def current_professional
    current_user&.professional
  end
end

