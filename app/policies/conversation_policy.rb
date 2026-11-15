class ConversationPolicy < ApplicationPolicy
  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.where(professional: user.professional) if user.role.to_s == "professional"

      scope.where(patient: user.patient)
    end
  end
end
