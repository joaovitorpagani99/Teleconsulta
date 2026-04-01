class Patient::BaseController < ApplicationController
  include PatientShared
  include RoleScoped
  layout "patient"

  before_action do
    require_role!(:patient)
  end
end
