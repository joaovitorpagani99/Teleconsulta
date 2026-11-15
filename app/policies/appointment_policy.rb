class AppointmentPolicy < ApplicationPolicy
  def show?
    record.video_room_participant?(user)
  end

  def cancel?
    record.video_room_participant?(user)
  end

  def video_room?
    record.video_room_participant?(user)
  end

  def accept?
    record.professional.user == user
  end

  def reschedule?
    record.patient.user == user
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.where(professional: user.professional) if user.role.to_s == "professional"

      scope.where(patient: user.patient)
    end
  end
end
