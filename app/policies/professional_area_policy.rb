class ProfessionalAreaPolicy < ApplicationPolicy
  def access?
    user.role.to_s == "professional"
  end
end
