class AppEntryController < ApplicationController
  before_action :authenticate_user!

  def show
    redirect_to dashboard_path_for(current_user)
  end
end
