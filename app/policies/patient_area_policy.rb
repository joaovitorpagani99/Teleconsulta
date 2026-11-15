class PatientAreaPolicy < ApplicationPolicy
  def access?
    user.role.to_s == "patient"
  end
end
