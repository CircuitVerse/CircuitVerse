# frozen_string_literal: true

class Api::V1::AuthenticationController < Api::V1::BaseController
  skip_after_action :verify_authorized

  before_action :set_oauth_user, only: %i[oauth_signup oauth_login]
  before_action :check_block_registration, only: %i[signup oauth_signup]

  # POST api/v1/auth/login
  def login
    @user = User.find_by(email: params[:email])
    if @user&.valid_password?(params[:password])
      token = JsonWebToken.encode(
        user_id: @user.id, username: @user.name, email: @user.email
      )
      render json: { token: token }, status: :accepted
    else
      Devise::Encryptor.digest(User, params[:password]) unless @user
      api_error(status: 401, errors: "invalid credentials")
    end
  end

  # POST api/v1/auth/signup
  def signup
    if User.exists?(email: params[:email])
      api_error(status: 409, errors: "user already exists")
    else
      @user = User.create!(signup_params)
      token = JsonWebToken.encode(
        user_id: @user.id, username: @user.name, email: @user.email
      )
      render json: { token: token }, status: :created
    end
  end

  # POST api/v1/oauth/login
  def oauth_login
    @user = User.find_by(email: @oauth_user["email"])
    if @user
      token = JsonWebToken.encode(
        user_id: @user.id, username: @user.name, email: @user.email
      )
      render json: { token: token }, status: :accepted
    else
      api_error(status: 401, errors: "invalid credentials")
    end
  end

  # POST api/v1/oauth/signup
  def oauth_signup
    if User.exists?(email: @oauth_user["email"])
      api_error(status: 409, errors: "user already exists")
    else
      @user = User.from_oauth(@oauth_user, params[:provider])
      if @user.errors.any?
        # @user has validation errors
        api_error(status: 422, errors: @user.errors)
      else
        token = JsonWebToken.encode(
          user_id: @user.id, username: @user.name, email: @user.email
        )
        render json: { token: token }, status: :created
      end
    end
  end

  # POST api/v1/forgot_password
  def forgot_password
    @user = User.find_by(email: params[:email])
    @user&.send_reset_password_instructions
    render json: { message: "If this email is registered, reset instructions have been sent." }
  end

  # GET /public_key.pem
  def public_key
    public_key = Rails.root.join("config/public.pem").open("r:UTF-8")
    send_file public_key
  end

  # GET /api/v1/jwks.json
  def jwks
    expires_in 5.minutes, public: true
    render json: JsonWebToken.public_jwks
  end

  private

    def set_oauth_user
      @oauth_user = OauthApiHandler.new(params[:access_token], params[:provider]).oauth_user
    end

    def login_params
      params.permit(:email, :password)
    end

    def signup_params
      params.permit(:name, :email, :password)
    end

    def oauth_params
      params.permit(:access_token, :provider)
    end

    def check_block_registration
      return unless Flipper.enabled?(:block_registration)

      api_error(status: 403, errors: "Registration is currently blocked")
    end
end
