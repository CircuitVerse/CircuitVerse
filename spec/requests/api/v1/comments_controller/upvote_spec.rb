# frozen_string_literal: true

require "rails_helper"

RSpec.describe Api::V1::CommentsController, "#upvote", type: :request do
  describe "upvote a comment" do
    let!(:creator) { FactoryBot.create(:user) }
    let!(:project) { FactoryBot.create(:project, project_access_type: "Public") }
    let!(:comment) do
      FactoryBot.create(
        :comment, creator: creator, thread: project.comment_thread
      )
    end

    context "when not authenticated" do
      before do
        put "/api/v1/comments/#{comment.id}/upvote", as: :json
      end

      it "returns status unauthorized" do
        expect(response).to have_http_status(:unauthorized)
        expect(response.parsed_body).to have_jsonapi_errors
      end
    end

    context "when authenticated but don't have upvote access" do
      before do
        token = get_auth_token(creator)
        put "/api/v1/comments/#{comment.id}/upvote",
            headers: { Authorization: "Token #{token}" }, as: :json
      end

      it "returns status forbidden" do
        expect(response).to have_http_status(:forbidden)
        expect(response.parsed_body).to have_jsonapi_errors
      end
    end

    context "when authenticated and & have upvote access" do
      before do
        token = get_auth_token(FactoryBot.create(:user))
        put "/api/v1/comments/#{comment.id}/upvote",
            headers: { Authorization: "Token #{token}" }, as: :json
      end

      it "returns status success & 'comment upvoted' message" do
        expect(response).to have_http_status(:ok)
        expect(response.parsed_body["message"]).to eq("comment upvoted")
      end
    end

    context "when voting on a comment in a private organization assignment submission" do
      before do
        @organization = FactoryBot.create(:organization)
        @primary_mentor = FactoryBot.create(:user)
        group = FactoryBot.create(:group, organization: @organization, primary_mentor: @primary_mentor)
        assignment = FactoryBot.create(:assignment, group: group)
        submission = FactoryBot.create(:project, author: creator, assignment: assignment,
                                                 project_access_type: "Private")
        @submission_comment = FactoryBot.create(:comment, creator: creator, thread: submission.comment_thread)
      end

      it "forbids an organization-only admin" do
        org_admin = FactoryBot.create(:user)
        FactoryBot.create(:organization_member, organization: @organization, user: org_admin, role: :admin)
        token = get_auth_token(org_admin)

        put "/api/v1/comments/#{@submission_comment.id}/upvote",
            headers: { Authorization: "Token #{token}" }, as: :json

        expect(response).to have_http_status(:forbidden)
      end

      it "allows the group's primary mentor" do
        token = get_auth_token(@primary_mentor)

        put "/api/v1/comments/#{@submission_comment.id}/upvote",
            headers: { Authorization: "Token #{token}" }, as: :json

        expect(response).to have_http_status(:ok)
      end
    end
  end
end
