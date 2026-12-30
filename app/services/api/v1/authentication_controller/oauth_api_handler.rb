# frozen_string_literal: true

class Api::V1::AuthenticationController
  class OauthApiHandler
    include CustomErrors

    # @param [String] access_token
    # @param [String] provider
    def initialize(access_token, provider)
      @access_token = access_token
      @provider = provider
    end

    # @return [Hash]
    def oauth_user
      case @provider
      when "google" then google_user
      when "facebook" then facebook_user
      when "github" then github_user
      else
        raise UnsupportedOAuthProvider
      end

      # raise Invalid Access Token exception if status is 4XX
      raise InvalidOAuthToken if @response.status.client_error?

      # raise if the provider returned any other unsuccessful status
      raise OAuthProviderUnavailable unless @response.status.success?

      # returns oauth user profile response
      parsed_response
    rescue HTTP::Error
      raise OAuthProviderUnavailable
    end

    private

      def google_user
        # @type [HTTP::Response]
        @response = HTTP.timeout(10)
                        .auth("Bearer #{@access_token}")
                        .get("https://www.googleapis.com/oauth2/v3/userinfo")
      end

      def facebook_user
        # @type [HTTP::Response]
        @response = HTTP.timeout(10)
                        .get("https://graph.facebook.com/v2.12/me" \
                             "?fields=name,email&access_token=#{@access_token}")
      end

      def github_user
        # @type [HTTP::Response]
        @response = HTTP.timeout(10)
                        .auth("token #{@access_token}")
                        .get("https://api.github.com/user")
      end

      # @return [Hash]
      def parsed_response
        JSON.parse(@response.body.to_s)
      end
  end
end
