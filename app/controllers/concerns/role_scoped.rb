module RoleScoped
  extend ActiveSupport::Concern

  included do
    before_action :authenticate_user!
  end

  private

  def require_role!(role)
    return if current_user&.role.to_s == role.to_s

    redirect_to dashboard_path, alert: "Voce nao tem permissao para acessar esta area."
  end
end
