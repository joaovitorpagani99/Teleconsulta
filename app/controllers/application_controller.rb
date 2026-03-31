class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  helper_method :current_user, :authenticated?, :patient_signed_in?, :professional_signed_in?

  private

  def current_user
    @current_user ||= User.includes(:patient, :professional).find_by(id: session[:user_id]) if session[:user_id]
  end

  def authenticated?
    current_user.present?
  end

  def patient_signed_in?
    current_user&.patient?
  end

  def professional_signed_in?
    current_user&.professional?
  end

  def require_authentication!
    return if authenticated?

    redirect_to new_session_path, alert: "Entre na sua conta para continuar."
  end

  def require_patient!
    require_authentication!
    return if patient_signed_in?

    redirect_to root_path, alert: "Esta area e exclusiva para pacientes."
  end

  def require_professional!
    require_authentication!
    return if professional_signed_in?

    redirect_to root_path, alert: "Esta area e exclusiva para profissionais."
  end

  def sign_in!(user)
    session[:user_id] = user.id
  end

  def sign_out!
    reset_session
  end

  def redirect_after_sign_in
    if current_user.professional?
      redirect_to professional_dashboard_path
    else
      redirect_to patient_dashboard_path
    end
  end
end
