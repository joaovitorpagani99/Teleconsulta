class PatientArea::BaseController < ApplicationController
  before_action :authenticate_user!
  before_action :authorize_area

  layout "patient"

  private

  def authorize_area
    authorize :patient_area, :access?
  end
end
