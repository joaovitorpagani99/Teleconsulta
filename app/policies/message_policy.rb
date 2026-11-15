class MessagePolicy < ApplicationPolicy
  def create?
    record.conversation.participant?(user)
  end
end
