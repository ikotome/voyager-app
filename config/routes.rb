Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check
  
  # 本番環境用の詳細ヘルスチェック
  get "health" => "health#index"
  get "health/simple" => "health#simple"

  # Defines the root path route ("/")
  root "game#explorer"

  # Main game routes
  get "controller", to: "game#controller"
  get "explorer", to: "game#explorer"
  get "status", to: "game#status"
  post "add_hint", to: "game#add_hint"
  get "latest_hint", to: "game#get_latest_hint"

  # API routes for Curiosity/WebAPI compatibility
  namespace :api do
    namespace :v0 do
      post "post", to: "rovers#post"
    end
  end

  # ActionCable route
  mount ActionCable.server => "/cable"
end
