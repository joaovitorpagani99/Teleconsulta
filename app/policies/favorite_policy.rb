class FavoritePolicy < ApplicationPolicy
  def create?
    record.patient.user == user
  end

  def destroy?
    record.patient.user == user
  end
end
