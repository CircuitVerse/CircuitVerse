# frozen_string_literal: true

RSpec.describe Api::V1::ThreadsController, "#subscribe", type: :request do
  describe "subscribe a thread" do
    let!(:user) { FactoryBot.create(:user) }
    let!(:project) { FactoryBot.create(:project, project_access_type: "Public") }

    context "when not authenticated" do
      before do
        put "/api/v1/threads/#{project.comment_thread.id}/subscribe", as: :json
      end

      it "returns status unauthorized" do
        expect(response).to have_http_status(:unauthorized)
        expect(response.parsed_body).to have_jsonapi_errors
      end
    end

    context "when authenticated but thread is already subscribed" do
      before do
        project.comment_thread.subscribe(user)
        token = get_auth_token(user)
        put "/api/v1/threads/#{project.comment_thread.id}/subscribe",
            headers: { Authorization: "Token #{token}" }, as: :json
      end

      it "returns status conflict & 'thread already subscribed' error" do
        expect(response).to have_http_status(:conflict)
        expect(response.parsed_body).to have_jsonapi_error("thread already subscribed")
      end
    end

    context "when authenticated & thread is not already subscribed" do
      before do
        token = get_auth_token(user)
        put "/api/v1/threads/#{project.comment_thread.id}/subscribe",
            headers: { Authorization: "Token #{token}" }, as: :json
      end

      it "returns status success & 'thread subscribed' message" do
        expect(response).to have_http_status(:ok)
        expect(response.parsed_body["message"]).to eq("thread subscribed")
      end
    end

    context "when subscribing to a private organization assignment submission thread" do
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

        put "/api/v1/threads/#{@submission.comment_thread.id}/subscribe",
            headers: { Authorization: "Token #{token}" }, as: :json

        expect(response).to have_http_status(:forbidden)
      end

      it "allows the group's primary mentor" do
        token = get_auth_token(@primary_mentor)

        put "/api/v1/threads/#{@submission.comment_thread.id}/subscribe",
            headers: { Authorization: "Token #{token}" }, as: :json

        expect(response).to have_http_status(:ok)
      end
    end
  end
end
