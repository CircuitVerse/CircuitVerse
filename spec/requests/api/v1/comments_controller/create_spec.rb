# frozen_string_literal: true

require "rails_helper"

RSpec.describe Api::V1::CommentsController, "#create", type: :request do
  include ActiveJob::TestHelper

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
      let!(:creator) { FactoryBot.create(:user) }
      let!(:subscriber) { FactoryBot.create(:user) }
      let!(:second_subscriber) { FactoryBot.create(:user) }

      before do
        project.comment_thread.subscribe(creator)
        project.comment_thread.subscribe(subscriber)
        project.comment_thread.subscribe(second_subscriber)
        token = get_auth_token(creator)
        perform_enqueued_jobs do
          post "/api/v1/threads/#{project.comment_thread.id}/comments",
               headers: { Authorization: "Token #{token}" },
               params: { body: "new_comment" }, as: :json
        end
      end

      it "returns status created & created comment" do
        expect(response).to have_http_status(:created)
        expect(response).to match_response_schema("comment")
      end

      it "notifies every subscriber except the creator" do
        expect(subscriber.noticed_notifications.where(type: "CommentNotification").count).to eq(1)
        expect(second_subscriber.noticed_notifications.where(type: "CommentNotification").count).to eq(1)
        expect(creator.noticed_notifications.where(type: "CommentNotification")).to be_empty
      end
    end

    context "when authenticated with thread open & invalid params" do
      let!(:creator) { FactoryBot.create(:user) }
      let!(:subscriber) { FactoryBot.create(:user) }
      let!(:second_subscriber) { FactoryBot.create(:user) }

      before do
        project.comment_thread.subscribe(creator)
        project.comment_thread.subscribe(subscriber)
        project.comment_thread.subscribe(second_subscriber)
        token = get_auth_token(creator)
        perform_enqueued_jobs do
          post "/api/v1/threads/#{project.comment_thread.id}/comments",
               headers: { Authorization: "Token #{token}" },
               params: { body: "" }, as: :json
        end
      end

      it "returns unprocessable content without notifying subscribers" do
        expect(response).to have_http_status(:unprocessable_content)
        expect(subscriber.noticed_notifications).to be_empty
        expect(second_subscriber.noticed_notifications).to be_empty
        expect(creator.noticed_notifications).to be_empty
      end
    end
  end
end
