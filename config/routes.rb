Rails.application.routes.draw do
  get "professionals/show"
  get "professionals/new"
  get "professionals/create"
  get "professionals/edit"
  get "professionals/update"
  get "patients/show"
  get "patients/new"
  get "patients/create"
  get "patients/edit"
  get "patients/update"
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  root "home#index"

  get "entrar", to: "sessions#new", as: :new_session
  post "entrar", to: "sessions#create", as: :session
  delete "sair", to: "sessions#destroy", as: :destroy_session

  get "cadastro/:role", to: "registrations#new", as: :sign_up
  post "cadastro", to: "registrations#create", as: :registrations

  resources :professionals, path: "profissionais", only: [ :index, :show ] do
    resources :appointment_requests, only: [ :create ]
  end

  namespace :patient, path: "paciente" do
    resource :dashboard, only: [ :show ], controller: :dashboard
    resources :appointment_requests, only: [ :update ]
  end

  namespace :professional, path: "profissional" do
    resource :dashboard, only: [ :show ], controller: :dashboard
    resource :profile, only: [ :edit, :update ], controller: :profile
    resources :availability_rules, only: [ :create, :destroy ]
    resources :availability_exceptions, only: [ :create, :destroy ]
    resources :appointment_requests, only: [ :update ]
  end
end
