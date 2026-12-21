# frozen_string_literal: true

require "rails_helper"

RSpec.describe Api::V1::GroupMembersController, "#update", type: :request do
  describe "set or revoke mentorship of a group member" do
    let!(:user) { FactoryBot.create(:user) }
    let!(:primary_mentor) { FactoryBot.create(:user) }
    let!(:group) { FactoryBot.create(:group, primary_mentor: primary_mentor) }
    let!(:group_member) { FactoryBot.create(:group_member, group: group, user: user, mentor: false) }

    context "when not authenticated" do
      before do
        patch "/api/v1/group/members/#{group_member.id}",
              params: { group_member: { mentor: true } }, as: :json
      end

      it "returns status unauthenticated" do
        expect(response).to have_http_status(:unauthorized)
        expect(response.parsed_body).to have_jsonapi_errors
      end
    end

    context "when authenticated as a user who is not the primary mentor" do
      before do
        token = get_auth_token(user)
        patch "/api/v1/group/members/#{group_member.id}",
              headers: { Authorization: "Token #{token}" },
              params: { group_member: { mentor: true } }, as: :json
      end

      it "returns status forbidden" do
        expect(response).to have_http_status(:forbidden)
        expect(response.parsed_body).to have_jsonapi_errors
        expect(group_member.reload.mentor).to be(false)
      end
    end

    context "when the group member does not exist" do
      before do
        token = get_auth_token(primary_mentor)
        patch "/api/v1/group/members/0",
              headers: { Authorization: "Token #{token}" },
              params: { group_member: { mentor: true } }, as: :json
      end

      it "returns status not_found" do
        expect(response).to have_http_status(:not_found)
        expect(response.parsed_body).to have_jsonapi_errors
      end
    end

    context "when authenticated as the primary mentor" do
      let(:token) { get_auth_token(primary_mentor) }

      it "makes the member a mentor and returns the updated member" do
        patch "/api/v1/group/members/#{group_member.id}",
              headers: { Authorization: "Token #{token}" },
              params: { group_member: { mentor: true } }, as: :json

        expect(response).to have_http_status(:accepted)
        expect(response).to match_response_schema("group_member")
        expect(response.parsed_body["data"]["attributes"]["mentor"]).to be(true)
        expect(group_member.reload.mentor).to be(true)
      end

      it "removes the mentor role when mentor is false" do
        group_member.update!(mentor: true)

        patch "/api/v1/group/members/#{group_member.id}",
              headers: { Authorization: "Token #{token}" },
              params: { group_member: { mentor: false } }, as: :json

        expect(response).to have_http_status(:accepted)
        expect(response).to match_response_schema("group_member")
        expect(response.parsed_body["data"]["attributes"]["mentor"]).to be(false)
        expect(group_member.reload.mentor).to be(false)
      end

      it "changes nothing when mentor is not given" do
        group_member.update!(mentor: true)

        patch "/api/v1/group/members/#{group_member.id}",
              headers: { Authorization: "Token #{token}" },
              params: { group_member: { mentor: nil } }, as: :json

        expect(response).to have_http_status(:no_content)
        expect(group_member.reload.mentor).to be(true)
      end
    end
  end
end
