module ProfessionalArea
  class DashboardController < BaseController
    def show
      @appointments = current_user.professional.appointments.includes(patient: :user).ordered.limit(5)
      @pending_appointments_count = current_user.professional.appointments.pending_acceptance.count
    end
  end
end
