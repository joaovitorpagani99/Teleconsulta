module PatientArea
  class BaseController < ApplicationController
    before_action :authenticate_user!
    before_action :ensure_patient!

    layout "patient"

    private

    def ensure_patient!
      return if current_user.role.to_s == "patient"

      redirect_to professional_root_path, alert: "Esta area e exclusiva para pacientes."
    end
  end
end
