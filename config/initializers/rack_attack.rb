# frozen_string_literal: true

class Rack::Attack
  class Request < ::Rack::Request
    # Take remote IP from Cloudfare's headers instead of rev proxy IP
    def remote_ip
      if ENV["CF_PROXY_ENABLED"]
      # Cloudflare stores remote IP in CF_CONNECTING_IP header
        @remote_ip ||= (env["HTTP_CF_CONNECTING_IP"] ||
                        env["action_dispatch.remote_ip"] ||
                        ip).to_s
      else
        @remote_ip ||= ip
      end
    end

    # Hack to get JSON request params
    # Reads from the IO stream and resets the stream
    def json_params
      @json_params ||= json_request? ? parse_json_body : {}
    end

    # Email used by the API email throttles. Follows Rails' param precedence
    # (query string first, then the request body) and ignores non-String values.
    def api_email
      email = self.GET["email"] || json_params["email"] || self.POST["email"]
      email.downcase if email.is_a?(String)
    end

    private

      # Only parse the body as JSON when Rails would, so the throttle and the
      # controller always read the same email.
      def json_request?
        media_type.present? && Mime::Type.lookup(media_type).symbol == :json
      rescue Mime::Type::InvalidMimeType
        false
      end

      def parse_json_body
        parsed = JSON.parse(env["rack.input"]&.read.to_s)
        parsed.is_a?(Hash) ? parsed : {}
      rescue JSON::ParserError
        {}
      ensure
        env["rack.input"]&.rewind
      end
  end

  # Disable if DISABLE_RACK_ATTACK and if env is not production
  # Disabled in test env in environments/test.rb
  Rack::Attack.enabled = !ENV["DISABLE_RACK_ATTACK"] unless Rails.env.production?

  ### Throttle Non Asset requests sitewide ###

  # Throttle by ip
  throttle('throttle non asset requests by ip', limit: 300, period: 5.minutes) do |req|
    req.remote_ip unless (req.path.start_with?('/assets') or req.path.start_with?('/uploads'))
  end

  ### Throttle logins ###

  # Throttle by IP
  throttle("throttle logins by ip", limit: 5, period: 20.seconds) do |req|
    req.remote_ip if req.path == "/users/sign_in" && req.post?
  end

  # Throttle by email
  throttle("throttle logins by email", limit: 5, period: 20.seconds) do |req|
    req.params.dig("user", "email")&.to_s&.downcase if req.path == "/users/sign_in" && req.post?
  end

  ### Throttle password resets ###

  # Throttle by IP
  throttle("throttle password resets by ip", limit: 5, period: 20.seconds) do |req|
    req.remote_ip if req.path == "/users/password" && req.post?
  end

  # Throttle by email
  throttle("throttle password resets by email", limit: 5, period: 20.seconds) do |req|
    req.params.dig("user", "email")&.to_s&.downcase if req.path == "/users/password" && req.post?
  end

  ### Throttle logins on API ###

  # Throttle by IP
  throttle("throttle api logins by ip", limit: 5, period: 20.seconds) do |req|
    req.remote_ip if req.path == "/api/v1/auth/login" && req.post?
  end

  # Throttle by email
  throttle("throttle api logins by email", limit: 5, period: 20.seconds) do |req|
    req.api_email if req.path == "/api/v1/auth/login" && req.post?
  end

  ### Throttle password resets on API ###

  # Throttle by IP
  throttle("throttle api password resets by ip", limit: 5, period: 20.seconds) do |req|
    req.remote_ip if req.path == "/api/v1/password/forgot" && req.post?
  end

  # Throttle by email
  throttle("throttle api password resets by email", limit: 5, period: 20.seconds) do |req|
    req.api_email if req.path == "/api/v1/password/forgot" && req.post?
  end

  self.throttled_responder = lambda do |_env|
    [429, # status
     {}, # headers
     ["Too many requests, please try again later"]] # body
  end
end