class ApplicationController < ActionController::Base
  allow_browser versions: :modern

  stale_when_importmap_changes

  include Pundit::Authorization

  rescue_from Pundit::NotAuthorizedError, with: :deny_access

  private

  def dashboard_path_for(user)
    user&.role.to_s == "professional" ? professional_root_path : patient_root_path
  end

  def after_sign_in_path_for(resource_or_scope)
    user = resource_or_scope.is_a?(User) ? resource_or_scope : current_user
    dashboard_path_for(user)
  end

  def after_sign_up_path_for(resource)
    dashboard_path_for(resource)
  end

  def deny_access
    return head :forbidden if request.format.json?

    redirect_to dashboard_path_for(current_user), alert: t("flash.authorization.denied")
  end
end
