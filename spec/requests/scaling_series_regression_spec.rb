# frozen_string_literal: true

require "rails_helper"

RSpec.describe "CircuitVerse Scaling Series Regression Specs", type: :request do
  describe JsonWebToken do
    it "memoizes a matched RSA keypair per process and round-trips tokens" do
      expect(JsonWebToken.private_key.object_id).to eq(JsonWebToken.private_key.object_id)
      expect(JsonWebToken.public_key.object_id).to eq(JsonWebToken.public_key.object_id)
      token = JsonWebToken.encode(user_id: 42, username: "test", email: "test@example.com")
      decoded = JsonWebToken.decode(token).first
      expect(decoded["user_id"]).to eq(42)
    end
  end

  describe "Api::V1::BaseController defensive pagination" do
    let!(:public_projects) { create_list(:project, 51, project_access_type: "Public") }

    it "returns 200 when page param is omitted on /api/v1/projects/search" do
      get "/api/v1/projects/search", params: { q: "Circuit" }
      expect(response).to have_http_status(:ok)
    end

    it "returns 200 when page param is malformed string or nested hash" do
      get "/api/v1/projects/search", params: { q: "Circuit", page: "garbage" }
      expect(response).to have_http_status(:ok)

      get "/api/v1/projects/search", params: { q: "Circuit", page: { number: { x: 1 } } }
      expect(response).to have_http_status(:ok)
    end

    it "clamps oversized page[size] to exactly MAX_PER_PAGE (50)" do
      get "/api/v1/projects", params: { page: { number: 1, size: 999_999 } }
      expect(response).to have_http_status(:ok)
      body = response.parsed_body
      expect(body["data"].length).to eq(Api::V1::BaseController::MAX_PER_PAGE)
    end
  end

  describe JwtTokenStrategy do
    let(:user) { create(:user, confirmed_at: Time.current) }
    let(:token) { JsonWebToken.encode(user_id: user.id, username: user.name, email: user.email) }

    it "does not increment sign_in_count on stateless JWT API reads" do
      expect {
        get "/api/v1/me", headers: { "Authorization" => "Token #{token}" }
      }.not_to change { user.reload.sign_in_count }
      expect(response).to have_http_status(:ok)
    end

    it "returns 401 instead of 500 for a deleted user token" do
      deleted_token = JsonWebToken.encode(user_id: -999_999, username: "gone", email: "gone@example.com")
      get "/api/v1/me", headers: { "Authorization" => "Token #{deleted_token}" }
      expect(response).to have_http_status(:unauthorized)
    end
  end
end
