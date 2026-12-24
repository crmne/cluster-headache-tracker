require "active_support/core_ext/integer/time"

Rails.application.configure do
  # The help chat's inbox in our Chatwoot (HelpChat): its website_token and hmac_token
  config.x.help_chat = Rails.application.credentials.chatwoot

  # What signs the reminders browsers show (PushSubscription): a public_key and private_key
  config.x.web_push = Rails.application.credentials.web_push

  # Settings specified here will take precedence over those in config/application.rb.

  # Code is not reloaded between requests.
  config.enable_reloading = false

  # Eager load code on boot for better performance and memory savings (ignored by Rake tasks).
  config.eager_load = true

  # Full error reports are disabled.
  config.consider_all_requests_local = false

  # Turn on fragment caching in view templates.
  config.action_controller.perform_caching = true

  # Cache assets for far-future expiry since they are all digest stamped.
  config.public_file_server.headers = { "cache-control" => "public, max-age=#{1.year.to_i}" }

  # Enable serving of images, stylesheets, and JavaScripts from an asset server.
  config.asset_host = "clusterheadachetracker.b-cdn.net"

  # Store uploaded files on the local file system (see config/storage.yml for options).
  config.active_storage.service = :local

  # Assume all access to the app is happening through a SSL-terminating reverse proxy.
  config.assume_ssl = true

  # Force all access to the app over SSL, use Strict-Transport-Security, and use secure cookies.
  config.force_ssl = true

  # Skip http-to-https redirect for the default health check endpoint.
  # config.ssl_options = { redirect: { exclude: ->(request) { request.path == "/up" } } }

  # Log structured request events to STDOUT. Avoid tag prefixes so JSON remains parseable.
  config.log_tags = []
  config.logger = ActiveSupport::Logger.new(STDOUT)
  config.action_dispatch.log_rescued_responses = false
  config.lograge.enabled = true
  config.lograge.formatter = Lograge::Formatters::Json.new
  config.lograge.keep_original_rails_log = false
  config.lograge.ignore_custom = lambda do |event|
    event.name.to_s.end_with?(".action_cable") && event.payload[:exception].nil?
  end
  config.lograge.before_format = lambda do |data, payload|
    if payload[:channel_class] || payload[:connection_class]
      data[:method] = "ACTIONCABLE"
      data[:path] = "#{data[:controller]}##{data[:action]}"
      data[:msg] = "ActionCable"
    end

    data
  end
  config.lograge.custom_options = lambda do |event|
    {
      time: Time.current.iso8601(6),
      level: event.payload[:exception] ? "ERROR" : "INFO",
      msg: "Request",
      request_id: event.payload[:request_id],
      host: event.payload[:host],
      remote_ip: event.payload[:remote_ip],
      user_id: event.payload[:user_id],
      exception: event.payload[:exception]&.first,
      exception_message: event.payload[:exception]&.last
    }.compact
  end

  # Change to "debug" to log everything (including potentially personally-identifiable information!)
  config.log_level = ENV.fetch("RAILS_LOG_LEVEL", "info")

  warn_only_logger = ActiveSupport::Logger.new(STDOUT)
  warn_only_logger.level = Logger::WARN
  config.action_cable.logger = warn_only_logger
  config.active_job.logger = warn_only_logger
  config.solid_queue.logger = warn_only_logger

  # Prevent health checks from clogging up the logs.
  config.silence_healthcheck_path = "/up"

  # Don't log any deprecations.
  config.active_support.report_deprecations = false

  # Replace the default in-process memory cache store with a durable alternative.
  config.cache_store = :solid_cache_store

  # Replace the default in-process and non-durable queuing backend for Active Job.
  config.active_job.queue_adapter = :solid_queue
  config.solid_queue.connects_to = { database: { writing: :queue } }


  # Ignore bad email addresses and do not raise email delivery errors.
  # Set this to true and configure the email server for immediate delivery to raise delivery errors.
  config.action_mailer.raise_delivery_errors = true
  config.action_mailer.perform_deliveries = true
  config.action_mailer.delivery_method = :smtp
  config.action_mailer.delivery_job = "MailDeliveryJob"

  # Set host to be used by links generated in mailer templates.
  config.action_mailer.default_url_options = { host: "clusterheadachetracker.com" }

  # Amazon SES in Frankfurt, with an SMTP user allowed to send as this domain only
  # (crmne/terraform, aws/ses_clusterheadachetracker.tf). Replies still reach
  # hello@ through Forward Email.
  config.action_mailer.smtp_settings = {
    user_name: Rails.application.credentials.dig(:ses, :user_name),
    password: Rails.application.credentials.dig(:ses, :password),
    address: "email-smtp.eu-central-1.amazonaws.com",
    port: 587,
    authentication: :plain,
    enable_starttls_auto: true
  }

  # Enable locale fallbacks for I18n (makes lookups for any locale fall back to
  # the I18n.default_locale when a translation cannot be found).
  config.i18n.fallbacks = true

  # Do not dump schema after migrations.
  config.active_record.dump_schema_after_migration = false

  # Only use :id for inspections in production.
  config.active_record.attributes_for_inspect = [ :id ]

  # Enable DNS rebinding protection and other `Host` header attacks.
  # config.hosts = [
  #   "example.com",     # Allow requests from example.com
  #   /.*\.example\.com/ # Allow requests from subdomains like `www.example.com`
  # ]
  #
  # Skip DNS rebinding protection for the default health check endpoint.
  # config.host_authorization = { exclude: ->(request) { request.path == "/up" } }
end
