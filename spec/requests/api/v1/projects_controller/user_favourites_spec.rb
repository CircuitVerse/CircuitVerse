# frozen_string_literal: true

require "rails_helper"

RSpec.describe Api::V1::ProjectsController, "#user_favourites", type: :request do
  describe "list all starred projects" do
    let!(:user_one) { FactoryBot.create(:user) }
    let!(:user_two) { FactoryBot.create(:user) }

    before do
      FactoryBot.create(
        :star, user: user_one, project: FactoryBot.create(
          :project, author: user_one
        )
      )
      FactoryBot.create(
        :star, user: user_one, project: FactoryBot.create(
          :project, project_access_type: "Public", author: user_one
        )
      )
      FactoryBot.create(
        :star, user: user_one, project: FactoryBot.create(
          :project, project_access_type: "Public", author: user_two
        )
      )
    end

    context "when not authenticated and fetches some user's favourites" do
      before do
        get "/api/v1/users/#{user_one.id}/favourites", as: :json
      end

      it "returns all public projects starred by user" do
        expect(response).to have_http_status(:ok)
        expect(response).to match_response_schema("projects")
        expect(response.parsed_body["data"].length).to eq(2)
      end
    end

    context "when authenticated as the user whose favourites are not being fetched" do
      before do
        token = get_auth_token(user_two)
        get "/api/v1/users/#{user_one.id}/favourites",
            headers: { Authorization: "Token #{token}" }, as: :json
      end

      it "returns all public projects starred by user" do
        expect(response).to have_http_status(:ok)
        expect(response).to match_response_schema("projects")
        expect(response.parsed_body["data"].length).to eq(2)
      end
    end

    context "when authenticated as the user whose favourites are being fetched" do
      before do
        token = get_auth_token(user_one)
        get "/api/v1/users/#{user_one.id}/favourites",
            headers: { Authorization: "Token #{token}" }, as: :json
      end

      it "returns all projects including privates starred by user" do
        expect(response).to have_http_status(:ok)
        expect(response).to match_response_schema("projects")
        expect(response.parsed_body["data"].length).to eq(3)
      end
    end

    context "when a user loses access to a previously starred private project" do
      before do
        organization = FactoryBot.create(:organization)
        group = FactoryBot.create(:group, organization: organization, primary_mentor: FactoryBot.create(:user))
        assignment = FactoryBot.create(:assignment, group: group)
        @private_submission = FactoryBot.create(:project, author: user_two, assignment: assignment,
                                                          project_access_type: "Private")
        @org_admin = FactoryBot.create(:user)
        @membership = FactoryBot.create(
          :organization_member,
          organization: organization,
          user: @org_admin,
          role: :admin
        )
        FactoryBot.create(:star, user: @org_admin, project: @private_submission)
      end

      it "returns the private submission while the organization admin still has access" do
        token = get_auth_token(@org_admin)
        get "/api/v1/users/#{@org_admin.id}/favourites",
            headers: { Authorization: "Token #{token}" }, as: :json

        expect(response).to have_http_status(:ok)
        expect(response.parsed_body["data"].pluck("id")).to include(@private_submission.id.to_s)
      end

      it "hides the private submission after the organization admin role is revoked" do
        @membership.update!(role: :member)
        token = get_auth_token(@org_admin)
        get "/api/v1/users/#{@org_admin.id}/favourites",
            headers: { Authorization: "Token #{token}" }, as: :json

        expect(response).to have_http_status(:ok)
        expect(response.parsed_body["data"].pluck("id")).not_to include(@private_submission.id.to_s)
      end

      it "keeps other users' private favourites hidden when fetched by another user" do
        token = get_auth_token(user_one)
        get "/api/v1/users/#{@org_admin.id}/favourites",
            headers: { Authorization: "Token #{token}" }, as: :json

        expect(response).to have_http_status(:ok)
        expect(response.parsed_body["data"].pluck("id")).not_to include(@private_submission.id.to_s)
      end
    end

    context "when a starred standalone project has a nil project_access_type" do
      let!(:null_access_project) do
        FactoryBot.create(:project, author: user_two, project_access_type: nil)
      end

      before do
        FactoryBot.create(:star, user: user_one, project: null_access_project)
        token = get_auth_token(user_one)
        get "/api/v1/users/#{user_one.id}/favourites",
            headers: { Authorization: "Token #{token}" }, as: :json
      end

      it "includes the standalone nil-access project in the starrer's own favourites" do
        expect(response).to have_http_status(:ok)
        expect(response.parsed_body["data"].pluck("id")).to include(null_access_project.id.to_s)
      end
    end
  end
end
