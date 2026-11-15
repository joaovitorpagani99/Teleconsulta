class PatientPolicy < ApplicationPolicy
  def profile?
    record.user == user
  end
end
