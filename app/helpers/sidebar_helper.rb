module SidebarHelper
  def patient_sidebar_items(current_path)
    [
      { label: "Dashboard", href: patient_root_path, icon: :dashboard, active: current_path == patient_root_path },
      { label: "Profissionais", href: patient_professionals_path, icon: :users, active: current_path.start_with?(patient_professionals_path) },
      { label: "Consultas", href: patient_appointments_path, icon: :calendar, active: current_path.start_with?(patient_appointments_path) },
      { label: "Mensagens", href: "#", icon: :messages, active: false },
      { label: "Perfil", href: "#", icon: :profile, active: false }
    ]
  end

  def professional_sidebar_items(current_path)
    [
      { label: "Dashboard", href: professional_root_path, icon: :dashboard, active: current_path == professional_root_path },
      { label: "Agenda", href: professional_appointments_path, icon: :calendar, active: current_path.start_with?(professional_appointments_path) },
      { label: "Pacientes", href: "#", icon: :users, active: false },
      { label: "Mensagens", href: "#", icon: :messages, active: false },
      { label: "Perfil", href: "#", icon: :stethoscope, active: false }
    ]
  end
end
