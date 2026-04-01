class HomeController < ApplicationController
  before_action :authenticate_user!, only: :show

  def index; end

  def show
    redirect_to app_root_path_for(current_user)
  end
end
