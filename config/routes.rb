Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  get  "login",  to: "sessions#new",     as: :login
  post "logout", to: "sessions#destroy", as: :logout
  get  "/auth/google_oauth2/callback", to: "omniauth_callbacks#google_oauth2"
  get  "/auth/failure",                to: "sessions#failure"

  get "privacy", to: "privacy#show"

  root "now#show"
  get "version",      to: "now#version"
  get "day(/:date)",  to: "days#show", as: :day, constraints: { date: /\d{4}-\d\d-\d\d/ }
  get "progress",     to: "progress#show"

  resources :taps, only: %i[new create]
  resources :entries, only: %i[new create edit update destroy] do
    collection do
      post :undo
      post :restore
      get  :export
      post :import
    end
    member { patch :place }
  end
  resources :missed_entries, only: %i[new create]

  resource :settings, only: %i[show update] do
    patch :step
    patch :alerts
    post  :sick
    post  :naps
  end
  resources :push_subscriptions, only: %i[create destroy]

  get "manifest",       to: "rails/pwa#manifest",       as: :pwa_manifest
  get "service-worker", to: "rails/pwa#service_worker", as: :pwa_service_worker
end
