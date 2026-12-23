# frozen_string_literal: true

require "rails_helper"

RSpec.describe Api::V1::CommentsController, "#index", type: :request do
  describe "get thread's comments" do
    let!(:private_project_author) { FactoryBot.create(:user) }
    let!(:public_project) { FactoryBot.create(:project, project_access_type: "Public") }
    let!(:private_project) { FactoryBot.create(:project, author: private_project_author) }

    context "when not authenticated & public project's comments are fetched" do
      before do
        create_comments_for(public_project)
        get "/api/v1/threads/#{public_project.comment_thread.id}/comments", as: :json
      end

      it "returns all comments" do
        expect(response).to have_http_status(:ok)
        expect(response).to match_response_schema("comments")
        expect(response.parsed_body["data"].length).to eq(3)
      end
    end

    context "when not authenticated & private project's comments are fetched" do
      before do
        create_comments_for(private_project)
        get "/api/v1/threads/#{private_project.comment_thread.id}/comments", as: :json
      end

      it "returns status forbidden" do
        expect(response).to have_http_status(:forbidden)
        expect(response.parsed_body).to have_jsonapi_errors
      end
    end

    context "when authenticated & public project's comments are fetched" do
      before do
        create_comments_for(public_project)
        token = get_auth_token(FactoryBot.create(:user))
        get "/api/v1/threads/#{public_project.comment_thread.id}/comments",
            headers: { Authorization: "Token #{token}" }, as: :json
      end

      it "returns all comments" do
        expect(response).to have_http_status(:ok)
        expect(response).to match_response_schema("comments")
        expect(response.parsed_body["data"].length).to eq(3)
      end
    end

    context "when authenticated but not as user whose private project's comments are fetched" do
      before do
        create_comments_for(private_project)
        token = get_auth_token(FactoryBot.create(:user))
        get "/api/v1/threads/#{private_project.comment_thread.id}/comments",
            headers: { Authorization: "Token #{token}" }, as: :json
      end

      it "returns status forbidden" do
        expect(response).to have_http_status(:forbidden)
        expect(response.parsed_body).to have_jsonapi_errors
      end
    end

    context "when authenticated as user whose private project's comments are fetched" do
      before do
        create_comments_for(private_project)
        token = get_auth_token(private_project_author)
        get "/api/v1/threads/#{private_project.comment_thread.id}/comments",
            headers: { Authorization: "Token #{token}" }, as: :json
      end

      it "returns all comments" do
        expect(response).to have_http_status(:ok)
        expect(response).to match_response_schema("comments")
        expect(response.parsed_body["data"].length).to eq(3)
      end
    end

    def create_comments_for(project)
      FactoryBot.create_list(
        :comment, 3,
        creator: FactoryBot.create(:user),
        thread: project.comment_thread
      )
    end

    context "when a commenter's account has been deleted" do
      before do
        commenter = FactoryBot.create(:user)
        FactoryBot.create(:comment, creator: commenter, thread: public_project.comment_thread)
        commenter.destroy!
        get "/api/v1/threads/#{public_project.comment_thread.id}/comments", as: :json
      end

      it "still returns the comment with a null creator_name" do
        expect(response.parsed_body["data"].first["attributes"]["has_edit_access"]).to be false
        expect(response.parsed_body["data"].first["attributes"]["has_delete_access"]).to be false
        expect(response).to have_http_status(:ok)
        expect(response).to match_response_schema("comments")
        expect(response.parsed_body["data"].first["attributes"]["creator_name"]).to be_nil
      end
    end
  end
end
