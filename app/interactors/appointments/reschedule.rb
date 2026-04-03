module Appointments
  class Reschedule
    include Interactor::Organizer

    organize PrepareReschedule,
             ValidateScheduleRule,
             ValidateTimeOff,
             ValidateConflict,
             PersistReschedule
  end
end
