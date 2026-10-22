module ProfessionalArea
  class DashboardController < BaseController
    def show
      appointments = current_user.professional.appointments
      @upcoming_appointments = appointments.active.upcoming.includes(patient: :user).ordered.limit(5)
      @completed_sessions_count = appointments.completed.count
      @pending_appointments_count = appointments.pending_acceptance.count
    end
  end
end
