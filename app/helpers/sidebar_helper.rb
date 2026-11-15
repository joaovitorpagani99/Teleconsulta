module SidebarHelper
  def patient_sidebar_items(current_path)
    [
      { label: "Dashboard", href: patient_root_path, icon: :dashboard, active: current_path == patient_root_path },
      { label: "Profissionais", href: patient_professionals_path, icon: :users, active: current_path.start_with?(patient_professionals_path) },
      { label: "Consultas", href: patient_appointments_path, icon: :calendar, active: current_path.start_with?(patient_appointments_path) },
      { label: "Mensagens", href: patient_messages_path, icon: :messages, active: current_path.start_with?(patient_messages_path) },
      { label: "Perfil", href: patient_profile_path, icon: :profile, active: current_path.start_with?(patient_profile_path) }
    ]
  end

  def professional_sidebar_items(current_path)
    [
      { label: "Dashboard", href: professional_root_path, icon: :dashboard, active: current_path == professional_root_path },
      { label: "Agenda", href: professional_appointments_path, icon: :calendar, active: current_path.start_with?(professional_appointments_path) },
      { label: t("professional_area.schedule.menu"), href: edit_professional_schedule_path, icon: :settings, active: current_path.start_with?(edit_professional_schedule_path) },
      { label: "Mensagens", href: professional_messages_path, icon: :messages, active: current_path.start_with?(professional_messages_path) },
      { label: "Perfil", href: professional_profile_path, icon: :stethoscope, active: current_path.start_with?(professional_profile_path) }
    ]
  end
end
