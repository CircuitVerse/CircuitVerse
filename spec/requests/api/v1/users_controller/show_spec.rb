# frozen_string_literal: true

require "rails_helper"

RSpec.describe Api::V1::UsersController, "#show", type: :request do
  describe "list a user" do
    let!(:user) { FactoryBot.create(:user) }

    context "when requested user does not exists" do
      before do
        get "/api/v1/users/0", as: :json
      end

      it "returns 404 :not_found and should have jsonapi errors" do
        expect(response).to have_http_status(:not_found)
        expect(response.parsed_body).to have_jsonapi_errors
      end
    end

    context "when not authenticated" do
      before do
        get "/api/v1/users/#{user.id}", as: :json
      end

      it "returns 401 :unauthorized and should have jsonapi errors" do
        expect(response).to have_http_status(:unauthorized)
        expect(response.parsed_body).to have_jsonapi_errors
      end
    end

    context "when authenticated" do
      before do
        token = get_auth_token(user)
        get "/api/v1/users/#{user.id}",
            headers: { Authorization: "Token #{token}" }, as: :json
      end

      it "returns the correct user" do
        expect(response).to have_http_status(:ok)
        expect(response).to match_response_schema("user")
      end

      it "includes private details for the user's own profile" do
        attributes = response.parsed_body["data"]["attributes"]

        expect(attributes["email"]).to eq(user.email)
        expect(attributes).to have_key("country")
        expect(attributes).to have_key("educational_institute")
      end
    end

    context "when authenticated as a regular user and requesting an admin" do
      let!(:admin) { FactoryBot.create(:user, :admin) }

      before do
        token = get_auth_token(user)
        get "/api/v1/users/#{admin.id}",
            headers: { Authorization: "Token #{token}" }, as: :json
      end

      it "shows the admin flag without private details" do
        expect(response).to have_http_status(:ok)

        attributes = response.parsed_body["data"]["attributes"]

        expect(attributes["admin"]).to be(true)
        expect(attributes).not_to have_key("email")
        expect(attributes).not_to have_key("country")
      end

      it "does not leak the admin's institute or subscription status" do
        attributes = response.parsed_body["data"]["attributes"]

        expect(attributes).not_to have_key("educational_institute")
        expect(attributes).not_to have_key("subscribed")
      end
    end

    context "when authenticated as a regular user and requesting another regular user" do
      let!(:other_user) { FactoryBot.create(:user, country: "US", educational_institute: "Caltech") }

      before do
        token = get_auth_token(user)
        get "/api/v1/users/#{other_user.id}",
            headers: { Authorization: "Token #{token}" }, as: :json
      end

      it "shows the admin flag set to false" do
        expect(response).to have_http_status(:ok)
        expect(response.parsed_body["data"]["attributes"]["admin"]).to be(false)
      end

      it "does not include the other user's profile details" do
        attributes = response.parsed_body["data"]["attributes"]

        expect(attributes).not_to have_key("email")
        expect(attributes).not_to have_key("country")
        expect(attributes).not_to have_key("educational_institute")
      end
    end

    context "when authenticated as an admin requesting their own profile" do
      let!(:admin) { FactoryBot.create(:user, :admin) }

      before do
        token = get_auth_token(admin)
        get "/api/v1/users/#{admin.id}",
            headers: { Authorization: "Token #{token}" }, as: :json
      end

      it "includes the admin's own email" do
        expect(response).to have_http_status(:ok)

        attributes = response.parsed_body["data"]["attributes"]

        expect(attributes["email"]).to eq(admin.email)
        expect(attributes["admin"]).to be(true)
      end
    end
  end
end
