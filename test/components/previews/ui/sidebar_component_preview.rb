# frozen_string_literal: true

class Ui::SidebarPreview < ViewComponent::Preview
  def patient
    render Ui::SidebarComponent.new(
      title: "Paciente",
      items: [
        { label: "Dashboard", href: "#", icon: :dashboard, active: true },
        { label: "Consultas", href: "#", icon: :calendar, active: false },
        { label: "Mensagens", href: "#", icon: :messages, active: false },
        { label: "Perfil", href: "#", icon: :profile, active: false },
        { label: "Configurações", href: "#", icon: :settings, active: false }
      ]
    ) do |sidebar|
      sidebar.with_brand { "S" }
      sidebar.with_footer do
        <<~HTML.html_safe
          <div class="flex items-center gap-3">
            <div class="flex h-10 w-10 items-center justify-center rounded-full bg-slate-100 text-sm font-semibold text-slate-700">
              JS
            </div>
            <div>
              <p class="text-sm font-medium text-slate-900">João Silva</p>
              <p class="text-xs text-slate-500">Paciente</p>
            </div>
          </div>
        HTML
      end
    end
  end

  def professional
    render Ui::SidebarComponent.new(
      title: "Profissional",
      items: [
        { label: "Dashboard", href: "#", icon: :dashboard, active: true },
        { label: "Agenda", href: "#", icon: :calendar, active: false },
        { label: "Pacientes", href: "#", icon: :users, active: false },
        { label: "Mensagens", href: "#", icon: :messages, active: false },
        { label: "Perfil", href: "#", icon: :stethoscope, active: false }
      ]
    ) do |sidebar|
      sidebar.with_brand { "S" }
      sidebar.with_footer do
        <<~HTML.html_safe
          <div class="flex items-center gap-3">
            <div class="flex h-10 w-10 items-center justify-center rounded-full bg-slate-100 text-sm font-semibold text-slate-700">
              AS
            </div>
            <div>
              <p class="text-sm font-medium text-slate-900">Dra. Ana Souza</p>
              <p class="text-xs text-slate-500">Psicóloga</p>
            </div>
          </div>
        HTML
      end
    end
  end

  def admin
    render Ui::SidebarComponent.new(
      title: "Administração",
      items: [
        { label: "Dashboard", href: "#", icon: :dashboard, active: true },
        { label: "Profissionais", href: "#", icon: :users, active: false },
        { label: "Pacientes", href: "#", icon: :users, active: false },
        { label: "Agenda", href: "#", icon: :calendar, active: false },
        { label: "Configurações", href: "#", icon: :settings, active: false }
      ],
      collapsed: false
    ) do |sidebar|
      sidebar.with_brand { "S" }
      sidebar.with_footer do
        <<~HTML.html_safe
          <div class="flex items-center gap-3">
            <div class="flex h-10 w-10 items-center justify-center rounded-full bg-slate-100 text-sm font-semibold text-slate-700">
              AD
            </div>
            <div>
              <p class="text-sm font-medium text-slate-900">Administrador</p>
              <p class="text-xs text-slate-500">Admin</p>
            </div>
          </div>
        HTML
      end
    end
  end
end
