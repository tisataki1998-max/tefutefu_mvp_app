Rails.application.routes.draw do
  resource :session, only: %i[ new create destroy ]
  resources :registrations, only: %i[ new create ]
  resource :account, only: :show
  resource :notebook, only: :show, controller: "notebook"
  resources :record_books, only: %i[ new create ]
  get "explore", to: "explore#index", as: :explore
  get "shared/record_pages/:signed_id", to: "record_pages#shared", as: :shared_record_page
  get "shared/record_pages/:signed_id/images/:id",
    to: "record_page_images#shared",
    as: :shared_record_page_image
  get "record_pages/:record_page_id/images/:id", to: "record_page_images#show", as: :record_page_image
  get "timeline", to: "timeline#index", as: :timeline
  resources :record_pages do
    member do
      get :confirm_destroy
    end
  end
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  root "home#index"
end
