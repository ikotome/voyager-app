Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Defines the root path route ("/")
  # root "posts#index"

  # Mimic Treasure Hunt App Routes
  root 'game#explorer'
  get 'controller', to: 'game#controller'
  get 'explorer', to: 'game#explorer'
  get 'status', to: 'game#status'
  post 'send_command', to: 'game#send_command'
  
  # ActionCable route
  mount ActionCable.server => '/cable'
end