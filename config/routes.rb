Rails.application.routes.draw do
  resources :researches do
    resource :favorite, only: [ :create, :destroy ], controller: :favorites

    collection do
      controller "researches/recipients" do
        get :search_user
        post :add_user
        post :remove_user
        post :add_group
      end
    end

    member do
      patch :complete

      controller "researches/attachments" do
        delete :remove_file
        get :download_files
      end

      controller "researches/exports" do
        get :export_csv
      end
    end

    resources :research_recipients, only: [] do
      member do
        patch :confirm
      end

      resource :answer, only: [ :new, :create ] do
        member do
          patch :confirm
        end
      end
    end
  end

  resources :user_contacts, only: [ :index, :create, :destroy ] do
    collection do
      get :search
    end
  end

  resources :groups, except: [ :show ]

  devise_for :users, controllers: {
    registrations: "users/registrations"
  }

  resources :users, only: [ :show ] do
    member do
      get :user_delete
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
  # root "posts#index"
  root to: "homes#top"
end
