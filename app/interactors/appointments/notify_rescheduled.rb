module Appointments
  class NotifyRescheduled
    include Interactor

    def call
      AppointmentMailer.with(appointment: context.appointment).rescheduled.deliver_later
    end
  end
end
