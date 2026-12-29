# frozen_string_literal: true

class JsonWebToken
  # Load matched private/public keypair atomically per process via File.read
  # so a worker cannot hold mismatched key generations across a file rotation.
  # Note: key rotation requires restarting Puma workers (or adding JWKS/multi-key verification).
  def self.keys
    @keys ||= {
      private: OpenSSL::PKey::RSA.new(File.read(Rails.root.join("config/private.pem"), encoding: "UTF-8")),
      public: OpenSSL::PKey::RSA.new(File.read(Rails.root.join("config/public.pem"), encoding: "UTF-8"))
    }.freeze
  end

  def self.encode(payload)
    payload[:rememberme] ||= true
    payload.reverse_merge!(meta(payload[:rememberme]))
    JWT.encode(payload, private_key, "RS256")
  end

  def self.decode(token)
    JWT.decode(token, public_key, true, algorithm: "RS256")
  end

  def self.meta(remember_me)
    {
      exp: expiration_time(remember_me).to_i
    }
  end

  def self.expiration_time(remember_me)
    if remember_me
      2.weeks.from_now
    else
      1.day.from_now
    end
  end

  def self.private_key
    keys[:private]
  end

  def self.public_key
    keys[:public]
  end
end
