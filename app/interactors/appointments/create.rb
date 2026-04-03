module Appointments
  class Create
    include Interactor::Organizer

    organize PrepareCreation,
             ValidateScheduleRule,
             ValidateTimeOff,
             ValidateConflict,
             Persist
  end
end
