# frozen_string_literal: true

require "rails_helper"

RSpec.describe Api::V1::CommentsController, "#create", type: :request do
  describe "create a comment" do
    let!(:project) { FactoryBot.create(:project, project_access_type: "Public") }

    context "when not authenticated" do
      before do
        post "/api/v1/threads/#{project.comment_thread.id}/comments", as: :json
      end

      it "returns status unauthorized" do
        expect(response).to have_http_status(:unauthorized)
        expect(response.parsed_body).to have_jsonapi_errors
      end
    end

    context "when authenticated but thread is closed" do
      before do
        project.comment_thread.close(FactoryBot.create(:user))

        token = get_auth_token(FactoryBot.create(:user))
        post "/api/v1/threads/#{project.comment_thread.id}/comments",
             headers: { Authorization: "Token #{token}" }, as: :json
      end

      it "returns status forbidden" do
        expect(response).to have_http_status(:forbidden)
        expect(response.parsed_body).to have_jsonapi_errors
      end
    end

    context "when authenticated with thread opened but empty body" do
      before do
        token = get_auth_token(FactoryBot.create(:user))
        post "/api/v1/threads/#{project.comment_thread.id}/comments",
             headers: { Authorization: "Token #{token}" },
             params: { body: "" }, as: :json
      end

      it "returns status unprocessable_identity & can't be blank error" do
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.parsed_body).to have_jsonapi_error("Comment can't be blank")
      end
    end

    context "when authenticated with thread open & valid params" do
      before do
        token = get_auth_token(FactoryBot.create(:user))
        post "/api/v1/threads/#{project.comment_thread.id}/comments",
             headers: { Authorization: "Token #{token}" },
             params: { body: "new_comment" }, as: :json
      end

      it "returns status created & created comment" do
        expect(response).to have_http_status(:created)
        expect(response).to match_response_schema("comment")
      end
    end

    context "when commenting on a private organization assignment submission" do
      let(:organization) { FactoryBot.create(:organization) }
      let(:primary_mentor) { FactoryBot.create(:user) }
      let(:group) { FactoryBot.create(:group, organization: organization, primary_mentor: primary_mentor) }
      let(:assignment) { FactoryBot.create(:assignment, group: group) }
      let(:submission) do
        FactoryBot.create(:project, author: FactoryBot.create(:user), assignment: assignment,
                                    project_access_type: "Private")
      end

      it "forbids an organization-only admin" do
        org_admin = FactoryBot.create(:user)
        FactoryBot.create(:organization_member, organization: organization, user: org_admin, role: :admin)
        token = get_auth_token(org_admin)

        post "/api/v1/threads/#{submission.comment_thread.id}/comments",
             headers: { Authorization: "Token #{token}" },
             params: { comment: { body: "new_comment" } }, as: :json

        expect(response).to have_http_status(:forbidden)
      end

      it "allows the group's primary mentor" do
        token = get_auth_token(primary_mentor)

        post "/api/v1/threads/#{submission.comment_thread.id}/comments",
             headers: { Authorization: "Token #{token}" },
             params: { comment: { body: "new_comment" } }, as: :json

        expect(response).to have_http_status(:created)
      end
    end
  end
end
