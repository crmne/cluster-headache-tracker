Rails.application.routes.draw do
  constraints(host: "www.#{AppConstants::CANONICAL_HOST}") do
    # Sends back the path as it came in. redirect() would parse it, and raise on
    # what scanners put in there.
    match "(*path)", via: :all, to: ->(env) {
      [ 301, { "location" => "https://#{AppConstants::CANONICAL_HOST}#{Rack::Request.new(env).fullpath}" }, [] ]
    }
  end

  get "users/edit", to: redirect("/settings")
  devise_for :users, controllers: {
    sessions: "users/sessions",
    registrations: "users/registrations"
  }
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest, defaults: { format: :json }
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Redirect old APK download URL to GitHub releases
  get "cluster-headache-tracker.apk", to: redirect(AppConstants::ANDROID_APK_URL, status: 302)


  get "llms.txt", to: "ai_visible_content#llms"
  get "llms-full.txt", to: "ai_visible_content#llms_full"
  get "llm.json", to: "ai_visible_content#llm"
  get "entity-map.json", to: "ai_visible_content#entity_map"
  get "ai/:resource_type/:slug", to: "ai_visible_content#resource",
    constraints: {
      resource_type: /entity|topic|page/,
      slug: /[a-z0-9-]+/
    }

  # Hotwire Native navigation helpers
  get "/recede_historical_location", to: "recede_historical_locations#show"

  # Public pages: English at the unprefixed URLs, translations under /de, /it and /es
  scope "(:locale)", locale: Regexp.union(AiVisibleContent::TRANSLATED_LOCALES) do
    root "home#index"

    get "faq", to: "home#faq", as: :faq
    get "imprint", to: "home#imprint", as: :imprint
    get "privacy-policy", to: "home#privacy_policy", as: :privacy_policy
    get "neurologist", to: "home#neurologist", as: :neurologist
    get "cluster-headache-diary", to: "home#cluster_headache_diary", as: :cluster_headache_diary
    get "cluster-headache-diary-template", to: "home#cluster_headache_diary_template", as: :cluster_headache_diary_template
    get "headache-diary-for-neurologist", to: "home#headache_diary_for_neurologist", as: :headache_diary_for_neurologist
    get "cluster-headache-oxygen-documentation", to: "home#cluster_headache_oxygen_documentation", as: :cluster_headache_oxygen_documentation
    get "sample-report", to: "home#sample_report", as: :sample_report
    get "cluster-headache-app", to: "home#cluster_headache_app", as: :cluster_headache_app
    get "open-source-headache-tracker", to: "home#open_source_headache_tracker", as: :open_source_headache_tracker
    get "delete-account", to: "home#delete_account", as: :delete_account
  end

  # Shared Logs
  get "shared_logs/:token", to: "shared_logs#index", as: :shared_logs

  # Charts
  get "charts", to: "charts#index"

  resource :share_link, only: %i[ show create destroy ]
  resource :headache_log_export, only: :show
  resource :headache_log_import, only: :create
  resource :headache_log_print, only: :show

  resources :headache_logs do
    scope module: :headache_logs do
      resource :ending, only: :create
      resource :wrap_up, only: %i[ show update ]
    end
    resources :photos, only: %i[ show destroy ], module: :headache_logs do
      resources :variants, only: :show, module: :photos, constraints: { id: /thumb|large/ }
    end
  end
  resource :current_attack, only: %i[ show create destroy ] do
    resources :pain_readings, only: :create, module: :current_attacks
  end

  resources :medications do
    scope module: :medications do
      resource :merge, only: :create
    end
  end
  resources :medication_doses, only: %i[ new create edit update destroy ]
  resource :medication_dose_export, only: :show
  resources :shadows, only: %i[ create edit update destroy ]
  resource :shadow_export, only: :show
  resource :timeline, only: :show

  resource :health_data_consent, only: %i[ show create ], path: "consent", controller: "users/health_data_consents"

  resource :recovery_code, only: %i[ show create ], path: "recovery-code", controller: "users/recovery_codes"
  resource :password_recovery, only: %i[ new create ], path: "forgot-password", path_names: { new: "" }, controller: "users/password_recoveries"
  resource :private_username, only: %i[ show update ], path: "choose-username", controller: "users/private_usernames"

  resource :settings, only: :show, controller: "users/settings"
  namespace :settings, module: :users do
    resource :username, only: :update
    resource :password, only: :update
    resource :preferences, only: :update
    resource :changelog_acknowledgement, only: :create
    resource :welcome_acknowledgement, only: :create
    resource :review_prompt, only: :create
    resources :reminders, only: :update, param: :kind
    resource :push_subscription, only: :create
    resource :account, only: :destroy
  end

  resource :feedback, only: [ :show, :new, :create, :destroy ], controller: "feedback" do
    get :thank_you
  end

  namespace :admin do
    root "dashboard#index"

    resources :users, only: %i[ index destroy ] do
      scope module: :users do
        resource :password_reset, only: :create
        resource :changelog_acknowledgement, only: :destroy
        resource :welcome_acknowledgement, only: :destroy
      end
    end
    resource :changelog_acknowledgements, only: :destroy
    resource :welcome_acknowledgements, only: :destroy

    resources :feedback_surveys, only: [ :index, :show, :destroy ] do
      collection do
        post :import
        delete :destroy_all
      end
    end
  end
end
