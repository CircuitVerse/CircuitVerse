# frozen_string_literal: true

require "rails_helper"

RSpec.describe Api::V1::ProjectsController, "#toggle_star", type: :request do
  describe "toggle starred condition for a particular project" do
    let!(:user) { FactoryBot.create(:user) }
    let!(:project) { FactoryBot.create(:project, author: user) }

    context "when not authenticated" do
      before do
        post "/api/v1/projects/#{project.id}/toggle-star", as: :json
      end

      it "returns status :not_authorized" do
        expect(response).to have_http_status(:unauthorized)
        expect(response.parsed_body).to have_jsonapi_errors
      end
    end

    context "when authenticated & stars a non existent project" do
      before do
        token = get_auth_token(user)
        post "/api/v1/projects/0/toggle-star",
             headers: { Authorization: "Token #{token}" }, as: :json
      end

      it "returns status :not_found" do
        expect(response).to have_http_status(:not_found)
        expect(response.parsed_body).to have_jsonapi_errors
      end
    end

    context "when stars another user's private project" do
      let!(:private_project) { FactoryBot.create(:project) }

      before do
        token = get_auth_token(user)
        post "/api/v1/projects/#{private_project.id}/toggle-star",
             headers: { Authorization: "Token #{token}" }, as: :json
      end

      it "returns status :forbidden" do
        expect(response).to have_http_status(:forbidden)
        expect(response.parsed_body).to have_jsonapi_errors
      end
    end

    context "when starring a private organization assignment submission" do
      before do
        @organization = FactoryBot.create(:organization)
        @primary_mentor = FactoryBot.create(:user)
        group = FactoryBot.create(:group, organization: @organization, primary_mentor: @primary_mentor)
        assignment = FactoryBot.create(:assignment, group: group)
        @submission = FactoryBot.create(:project, author: FactoryBot.create(:user), assignment: assignment,
                                                  project_access_type: "Private")
      end

      it "forbids an organization-only admin" do
        org_admin = FactoryBot.create(:user)
        FactoryBot.create(:organization_member, organization: @organization, user: org_admin, role: :admin)
        token = get_auth_token(org_admin)

        post "/api/v1/projects/#{@submission.id}/toggle-star",
             headers: { Authorization: "Token #{token}" }, as: :json

        expect(response).to have_http_status(:forbidden)
      end

      it "allows the group's primary mentor" do
        token = get_auth_token(@primary_mentor)

        post "/api/v1/projects/#{@submission.id}/toggle-star",
             headers: { Authorization: "Token #{token}" }, as: :json

        expect(response).to have_http_status(:ok)
      end
    end

    context "when stars an unstarred project" do
      before do
        token = get_auth_token(user)
        post "/api/v1/projects/#{project.id}/toggle-star",
             headers: { Authorization: "Token #{token}" }, as: :json
      end

      it "returns status :ok & starred message" do
        expect(response).to have_http_status(:ok)
        expect(response.parsed_body["message"]).to eq("Starred successfully!")
      end
    end

    context "when unstars a starred project" do
      before do
        FactoryBot.create(:star, project: project, user: user)
        token = get_auth_token(user)
        post "/api/v1/projects/#{project.id}/toggle-star",
             headers: { Authorization: "Token #{token}" }, as: :json
      end

      it "returns status :ok & starred message" do
        expect(response).to have_http_status(:ok)
        expect(response.parsed_body["message"]).to eq("Unstarred successfully!")
      end
    end
  end
end
