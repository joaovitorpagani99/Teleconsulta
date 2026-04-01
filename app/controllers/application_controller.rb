class ApplicationController < ActionController::Base
  include Pundit::Authorization

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  private

  def app_root_path_for(user)
    helpers = Rails.application.routes.url_helpers
    user&.role.to_s == "professional" ? helpers.professional_root_path : helpers.patient_root_path
  end

  def after_sign_in_path_for(resource_or_scope)
    user = resource_or_scope.is_a?(User) ? resource_or_scope : current_user
    app_root_path_for(user)
  end

  def after_sign_up_path_for(resource)
    app_root_path_for(resource)
  end
end
