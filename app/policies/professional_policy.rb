class ProfessionalPolicy < ApplicationPolicy
  def profile?
    record.user == user
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.listed
    end
  end
end
