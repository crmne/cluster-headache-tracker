require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module ClusterHeadacheTracker
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1
    config.active_support.isolation_level = :fiber

    # Photos are only served by authenticated controllers, never by Active Storage's
    # public blob routes, whose signed URLs work for anyone who gets hold of them.
    config.active_storage.draw_routes = false

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[active_storage assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")

    # Health data is encrypted at rest (ContentEncryption); the keys are
    # active_record_encryption in the credentials. Every row is encrypted, so
    # reading plain text from those columns raises.
    config.active_record.encryption.support_unencrypted_data = false

    # Until every username is encrypted (User::PrivateUsername), looking one up
    # tries both the ciphertext and the plain text.
    config.active_record.encryption.extend_queries = true

    # Production consoles ask who is typing and why, keep what was typed for a
    # year, and show encrypted data only after `decrypt!` and a reason.
    config.console1984.ask_for_username_if_empty = true
    config.console1984.incinerate_after = 1.year

    # The native apps fetch their navigation rules at launch, so a fix there must
    # reach them right away: revalidate instead of caching for as long as assets.
    config.middleware.insert_before ActionDispatch::Static, Rack::Static,
      urls: [ "/configurations/" ], root: Rails.root.join("public").to_s,
      header_rules: [ [ :all, { "cache-control" => "no-cache" } ] ]

    config.i18n.available_locales = %i[ en de it es ]
    config.i18n.default_locale = :en
  end
end
