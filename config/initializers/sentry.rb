# frozen_string_literal: true

Sentry.init do |config|
  config.dsn = ENV.fetch("SENTRY_DSN", nil)
  config.breadcrumbs_logger = %i[active_support_logger http_logger]

  traces_rate = ENV.fetch("SENTRY_TRACES_SAMPLE_RATE", "0.1").to_f
  config.traces_sample_rate = traces_rate
  config.traces_sampler = lambda do |sampling_context|
    next 0.0 if sampling_context.dig(:env, "PATH_INFO") == "/up"

    traces_rate
  end

  config.profiles_sample_rate = ENV.fetch("SENTRY_PROFILES_SAMPLE_RATE", "0.1").to_f

  config.excluded_exceptions += %w[ActionController::RoutingError ActiveRecord::RecordNotFound]
end
