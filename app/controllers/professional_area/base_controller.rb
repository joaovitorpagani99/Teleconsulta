class ProfessionalArea::BaseController < ApplicationController
  before_action :authenticate_user!
  before_action :authorize_area

  layout "professional"

  private

  def authorize_area
    authorize :professional_area, :access?
  end
end
