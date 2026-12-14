# frozen_string_literal: true

class Rack::Attack
  class Request < ::Rack::Request
    # Take remote IP from Cloudfare's headers instead of rev proxy IP
    def remote_ip
      @remote_ip ||= if ActiveModel::Type::Boolean.new.cast(ENV.fetch("CF_PROXY_ENABLED", nil))
        (env["HTTP_CF_CONNECTING_IP"] || env["action_dispatch.remote_ip"] || ip).to_s
      else
        ip
      end
    end

    # Hack to get JSON request params
    # Reads from the IO stream and resets the stream
    def json_params
      unless @json_params
        @json_params = JSON.parse env["rack.input"].read
        env["rack.input"].rewind
      end
      @json_params
    end
  end

  # Disable if DISABLE_RACK_ATTACK and if env is not production
  # Disabled in test env in environments/test.rb
  unless Rails.env.production?
    Rack::Attack.enabled = !ActiveModel::Type::Boolean.new.cast(ENV.fetch("DISABLE_RACK_ATTACK", nil))
  end

  ### Throttle Non Asset requests sitewide ###

  # Throttle by ip
  throttle("throttle non asset requests by ip", limit: 300, period: 5.minutes) do |req|
    unless req.path == "/up" || req.path.start_with?("/assets", "/uploads", "/simulator-v0", "/simulator-v1")
      req.remote_ip
    end
  end

  ### Throttle logins ###

  # Throttle by IP
  throttle("throttle logins by ip", limit: 5, period: 20.seconds) do |req|
    req.remote_ip if req.path == "/users/sign_in" && req.post?
  end

  # Throttle by email
  throttle("throttle logins by email", limit: 5, period: 20.seconds) do |req|
    if req.path == "/users/sign_in" && req.post?
      user_params = req.params["user"]
      user_params["email"]&.to_s&.downcase if user_params.is_a?(Hash)
    end
  end

  ### Throttle signups ###

  throttle("throttle signups by ip", limit: 10, period: 1.minute) do |req|
    req.remote_ip if req.post? && req.path.match?(%r{\A/users(?:\.[^./]+)?\z})
  end

  ### Throttle password resets ###

  # Throttle by IP
  throttle("throttle password resets by ip", limit: 5, period: 20.seconds) do |req|
    req.remote_ip if req.path == "/users/password" && req.post?
  end

  # Throttle by email
  throttle("throttle password resets by email", limit: 5, period: 20.seconds) do |req|
    if req.path == "/users/password" && req.post?
      user_params = req.params["user"]
      user_params["email"]&.to_s&.downcase if user_params.is_a?(Hash)
    end
  end

  ### Throttle logins & signups on API ###

  # Throttle by IP
  throttle("throttle api logins by ip", limit: 5, period: 20.seconds) do |req|
    req.remote_ip if req.path == "/api/v1/auth/login" && req.post?
  end

  # Throttle by email
  throttle("throttle api logins by email", limit: 5, period: 20.seconds) do |req|
    req.json_params["email"].to_s.downcase if req.path == "/api/v1/auth/login" && req.post?
  end

  throttle("throttle api signups by ip", limit: 10, period: 1.minute) do |req|
    req.remote_ip if req.post? && req.path.match?(%r{\A/api/v1/auth/signup(?:\.[^./]+)?\z})
  end

  ### Throttle password resets on API ###

  # Throttle by IP
  throttle("throttle api password resets by ip", limit: 5, period: 20.seconds) do |req|
    req.remote_ip if req.path == "/api/v1/password/forgot" && req.post?
  end

  # Throttle by email
  throttle("throttle api password resets by email", limit: 5, period: 20.seconds) do |req|
    req.json_params["email"].to_s.downcase if req.path == "/api/v1/password/forgot" && req.post?
  end

  ### Throttle Verilog compilation (spawns yosys subprocess) ###

  throttle("throttle verilog compilation by ip", limit: 20, period: 1.minute) do |req|
    req.remote_ip if req.post? && req.path.match?(%r{\A(?:/api/v1)?/simulator/verilogcv(?:\.[^./]+)?\z})
  end

  self.throttled_responder = lambda do |request|
    match_data = request.env["rack.attack.match_data"]
    headers = { "content-type" => "text/plain" }
    if match_data
      now = match_data[:epoch_time]
      headers["retry-after"] = (match_data[:period] - (now % match_data[:period])).to_s
    end
    [429, headers, ["Too many requests, please try again later"]]
  end
end
