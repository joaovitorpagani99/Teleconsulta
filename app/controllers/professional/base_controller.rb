class Professional::BaseController < ApplicationController
  include ProfessionalShared
  include RoleScoped
  layout "professional"

  before_action do
    require_role!(:professional)
  end
end
