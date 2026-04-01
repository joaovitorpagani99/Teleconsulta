class DashboardsController < ApplicationController
  before_action :authenticate_user!

  def show
    redirect_to dashboard_path_for(current_user)
  end

  def patient
    return if current_user.role.to_s == "patient"

    redirect_to professional_dashboard_path, alert: "Esta area e exclusiva para pacientes."
  end

  def professional
    return if current_user.role.to_s == "professional"

    redirect_to patient_dashboard_path, alert: "Esta area e exclusiva para profissionais."
  end
end

