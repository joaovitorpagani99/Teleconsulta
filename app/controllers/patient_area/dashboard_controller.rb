class PatientArea::DashboardController < PatientArea::BaseController
  def show
    appointments = current_user.patient.appointments
    @upcoming_appointments = appointments.active.upcoming.includes(:professional).ordered.limit(5)
    @completed_sessions_count = appointments.completed.count
    @goals = current_user.patient.associated_conditions_list
    @favorite_professionals = current_user.patient.favorite_professionals.listed.order(:full_name)

    Conversation.ensure_for_appointments!(@upcoming_appointments)
    @conversation_ids_by_professional = current_user.patient.conversations.pluck(:professional_id, :id).to_h
  end
end
