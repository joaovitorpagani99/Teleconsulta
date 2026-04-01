module ProfessionalArea
  class BaseController < ApplicationController
    before_action :authenticate_user!
    before_action :ensure_professional!

    layout "professional"

    private

    def ensure_professional!
      return if current_user.role.to_s == "professional"

      redirect_to patient_root_path, alert: "Esta area e exclusiva para profissionais."
    end
  end
end
