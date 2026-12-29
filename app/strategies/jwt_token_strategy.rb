# frozen_string_literal: true

class JwtTokenStrategy < Warden::Strategies::Base
  def valid?
    token.present?
  end

  def store?
    false
  end

  def authenticate!
    payload = JsonWebToken.decode(token).first
    user = User.find_by(id: payload["user_id"])
    if user
      env["devise.skip_trackable"] = true
      success!(user)
    else
      fail!("Invalid token")
    end
  rescue JWT::ExpiredSignature
    fail!("Auth token has expired")
  rescue JWT::DecodeError
    fail!("Invalid token")
  end

  private

    def token
      @token ||= env.fetch("HTTP_AUTHORIZATION", "").split.last
    end
end
