class ProfessionalArea::BaseController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_professional!

  layout "professional"

  private

  def ensure_professional!
    return if current_user.role.to_s == "professional"

    redirect_to patient_root_path, alert: t("flash.areas.professionals_only")
  end
end
