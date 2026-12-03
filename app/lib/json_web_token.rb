# frozen_string_literal: true

require "base64"

class JsonWebToken
  MIN_RSA_BITS = 2048
  PREVIOUS_PUBLIC_KEY_PATH = "config/public_previous.pem"

  def self.encode(payload)
    payload[:rememberme] ||= true
    payload.reverse_merge!(meta(payload[:rememberme]))
    key = private_key
    jwk = jwk_for(key)
    JWT.encode(payload, key, algorithm_for(key), { kid: jwk.kid })
  end

  def self.decode(token)
    header = extract_header(token)
    kid = header["kid"]
    if kid.is_a?(String) && !kid.empty?
      jwk = verification_jwks.find { |candidate| candidate.kid == kid }
      raise JWT::DecodeError, "Unknown key id" unless jwk

      verify_key = jwk.verify_key
      JWT.decode(token, verify_key, true, algorithm: algorithm_for(verify_key))
    else
      decode_legacy(token)
    end
  end

  # Verify legacy tokens issued without a kid header.
  def self.decode_legacy(token)
    key = public_key
    JWT.decode(token, key, true, algorithm: algorithm_for(key))
  rescue JWT::VerificationError, JWT::IncorrectAlgorithm
    prev = previous_public_key
    raise unless prev

    JWT.decode(token, prev, true, algorithm: algorithm_for(prev))
  end

  def self.verification_jwks
    keys = [public_key, previous_public_key].compact
    JWT::JWK::Set.new(keys.map { |key| jwk_for(key) })
  end

  def self.public_jwks
    {
      keys: verification_jwks.map do |jwk|
        jwk.export.merge(use: "sig", alg: algorithm_for(jwk.verify_key))
      end
    }
  end

  def self.jwk_for(key)
    JWT::JWK.new(key, kid_generator: ::JWT::JWK::Thumbprint)
  end

  def self.extract_header(token)
    header = JWT::EncodedToken.new(token).header
    raise JWT::DecodeError, "Invalid JWT header" unless header.is_a?(Hash)

    header
  rescue NoMethodError, TypeError
    raise JWT::DecodeError, "Invalid JWT header"
  end

  def self.meta(remember_me)
    {
      exp: expiration_time(remember_me).to_i
    }
  end

  # if remember_me is not defined expiration time is set 14 days by default
  def self.expiration_time(remember_me)
    if remember_me
      2.weeks.from_now
    else
      1.day.from_now
    end
  end

  def self.algorithm_for(key)
    case key
    when OpenSSL::PKey::RSA
      raise ArgumentError, "RSA JWT keys must be at least #{MIN_RSA_BITS} bits" if key.n.num_bits < MIN_RSA_BITS

      "RS256"
    when OpenSSL::PKey::EC
      raise ArgumentError, "EC JWT keys must use prime256v1" unless key.group.curve_name == "prime256v1"

      "ES256"
    else
      raise ArgumentError, "Unsupported JWT key type: #{key.class}"
    end
  end

  def self.private_key
    read_key("config/private.pem")
  end

  def self.public_key
    read_key("config/public.pem")
  end

  # Optional previous key for zero-downtime rotation (raw/base64 env or PEM file).
  def self.previous_public_key
    key = if ENV["JWT_PREVIOUS_PUBLIC_KEY"].present?
      parse_pem_or_base64(ENV["JWT_PREVIOUS_PUBLIC_KEY"])
    else
      read_key(PREVIOUS_PUBLIC_KEY_PATH)
    end
    algorithm_for(key)
    key
  rescue Errno::ENOENT
    nil
  rescue OpenSSL::PKey::PKeyError, ArgumentError => e
    Rails.logger.warn("Ignoring invalid previous JWT public key: #{e.message}") if defined?(Rails.logger) && Rails.logger
    nil
  end

  def self.parse_pem_or_base64(value)
    normalized = value.gsub("\\n", "\n")
    pem = normalized.include?("-----BEGIN ") ? normalized : Base64.decode64(value)
    OpenSSL::PKey.read(pem)
  end

  def self.read_key(relative_path)
    OpenSSL::PKey.read(Rails.root.join(relative_path).read(encoding: "UTF-8"))
  end
end
