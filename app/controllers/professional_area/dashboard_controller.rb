class ProfessionalArea::DashboardController < ProfessionalArea::BaseController
  def show
    appointments = current_user.professional.appointments
    @upcoming_appointments = appointments.active.upcoming.includes(patient: :user).ordered.limit(5)
    @completed_sessions_count = appointments.completed.count
    @pending_appointments_count = appointments.pending_acceptance.count

    Conversation.ensure_for_appointments!(@upcoming_appointments)
    conversations = current_user.professional.conversations.where(patient_id: @upcoming_appointments.map(&:patient_id))
    @conversation_ids_by_patient = conversations.to_h { |conversation| [ conversation.patient_id, conversation.id ] }
    @unread_counts_by_patient = conversations.to_h { |conversation| [ conversation.patient_id, conversation.unread_count_for(current_user) ] }
  end
end
