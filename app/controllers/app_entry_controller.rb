# /app sozinho não tem tela: manda cada usuário para a área do seu papel.
class AppEntryController < ApplicationController
  before_action :authenticate_user!

  def show
    redirect_to dashboard_path_for(current_user)
  end
end
