Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  root "home#index"

  devise_for :users, controllers: {
    registrations: "users/registrations"
  }

  devise_scope :user do
    post "users/sign_up/account", to: "users/registrations#account", as: :account_users_registration
    get "users/sign_up/profile", to: "users/registrations#profile", as: :profile_users_registration
  end

  get "dashboard", to: "dashboards#show", as: :dashboard
  get "dashboard/patient", to: "dashboards#patient", as: :patient_dashboard
  get "dashboard/professional", to: "dashboards#professional", as: :professional_dashboard

  resources :patient
  resources :professional
end
