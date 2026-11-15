Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  root "home#index"
  resource :privacy_policy, only: :show, path: "privacidade"
  resource :terms, only: :show, path: "termos"

  devise_for :users, controllers: {
    registrations: "users/registrations",
    omniauth_callbacks: "users/omniauth_callbacks"
  }

  devise_scope :user do
    post "users/sign_up/account", to: "users/registrations#account", as: :account_users_registration
    get "users/sign_up/profile", to: "users/registrations#profile", as: :profile_users_registration
  end

  get "app", to: "app_entry#show", as: :app_entry

  namespace :patient_area, path: "app/paciente", as: :patient do
    root to: "dashboard#show"
    resource :profile, only: %i[show edit update], path: "perfil"
    resources :messages, only: %i[index create], path: "mensagens"
    resources :appointments, only: %i[index show] do
      resource :reschedule, only: %i[new create], path: "reagendar", path_names: { new: "" }
      resource :video_room, only: :show, path: "video" do
        resource :ice_servers, only: :create, path: "ice-servers", controller: "video_room_ice_servers"
        resource :technical_issue, only: :create, path: "problema-tecnico"
      end
      patch :cancel, on: :member
    end
    resources :professionals, only: %i[index show] do
      resource :favorite, only: %i[create destroy]
      resource :appointment, only: %i[new create], controller: "appointments", path: "agendamento", path_names: { new: "" }
    end
  end

  namespace :professional_area, path: "app/profissional", as: :professional do
    root to: "dashboard#show"
    resource :profile, only: %i[show edit update], path: "perfil"
    resource :schedule, only: %i[edit update], path: "horarios"
    resources :messages, only: %i[index create], path: "mensagens"
    resources :appointments, only: %i[index show] do
      resource :video_room, only: :show, path: "video" do
        resource :ice_servers, only: :create, path: "ice-servers", controller: "video_room_ice_servers"
        resource :technical_issue, only: :create, path: "problema-tecnico"
      end
      patch :accept, on: :member
      patch :cancel, on: :member
    end
  end

  if Rails.env.development?
    mount ViewComponent::Engine, at: "/rails/view_components"
  end
end
