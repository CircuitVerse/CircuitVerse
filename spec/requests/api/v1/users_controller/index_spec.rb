# frozen_string_literal: true

require "rails_helper"

RSpec.describe Api::V1::UsersController, "#index", type: :request do
  describe "list all users" do
    let!(:users_list) { FactoryBot.create_list(:user, 5) }

    context "when not authenticated" do
      before do
        get "/api/v1/users", as: :json
      end

      it "returns 401 :unauthorized and should have jsonapi errors" do
        expect(response).to have_http_status(:unauthorized)
        expect(response.parsed_body).to have_jsonapi_errors
      end
    end

    context "when authenticated" do
      before do
        token = get_auth_token(users_list.last)
        get "/api/v1/users", headers: { Authorization: "Token #{token}" }, as: :json
      end

      it "returns the correct users" do
        expect(response).to have_http_status(:ok)
        expect(response).to match_response_schema("users")
      end
    end

    context "when an admin is in the list" do
      let!(:admin) { FactoryBot.create(:user, :admin) }

      before do
        token = get_auth_token(users_list.last)
        get "/api/v1/users", headers: { Authorization: "Token #{token}" }, as: :json
      end

      it "returns the admin's public details to a regular user" do
        expect(response).to have_http_status(:ok)

        admin_json = response.parsed_body["data"].find { |u| u["id"] == admin.id.to_s }
        attributes = admin_json["attributes"]

        expect(attributes["name"]).to eq(admin.name)
        expect(attributes["admin"]).to be(true)
      end

      it "does not leak the admin's email or profile details" do
        admin_json = response.parsed_body["data"].find { |u| u["id"] == admin.id.to_s }
        attributes = admin_json["attributes"]

        expect(attributes).not_to have_key("email")
        expect(attributes).not_to have_key("country")
        expect(attributes).not_to have_key("educational_institute")
        expect(attributes).not_to have_key("subscribed")
      end

      it "does not leak the admin's timestamps" do
        admin_json = response.parsed_body["data"].find { |u| u["id"] == admin.id.to_s }
        attributes = admin_json["attributes"]

        expect(attributes).not_to have_key("created_at")
        expect(attributes).not_to have_key("updated_at")
      end
    end

    context "when a regular user is in the list" do
      before do
        token = get_auth_token(users_list.last)
        get "/api/v1/users", headers: { Authorization: "Token #{token}" }, as: :json
      end

      it "includes the admin flag set to false" do
        regular_json = response.parsed_body["data"].find { |u| u["id"] == users_list.first.id.to_s }

        expect(regular_json["attributes"]["admin"]).to be(false)
      end

      it "does not include the regular user's private details" do
        regular_json = response.parsed_body["data"].find { |u| u["id"] == users_list.first.id.to_s }
        attributes = regular_json["attributes"]

        expect(attributes).not_to have_key("email")
        expect(attributes).not_to have_key("country")
        expect(attributes).not_to have_key("educational_institute")
      end
    end
  end
end
