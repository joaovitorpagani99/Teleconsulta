module Appointments
  class NotifyRequested
    include Interactor

    def call
      AppointmentMailer.with(appointment: context.appointment).requested.deliver_later
    end
  end
end
