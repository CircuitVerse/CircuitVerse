# frozen_string_literal: true

require "rails_helper"

RSpec.describe Api::V1::GroupMembersController, "#update", type: :request do
  describe "update group member mentorship" do
    let!(:user) { FactoryBot.create(:user) }
    let!(:primary_mentor) { FactoryBot.create(:user) }
    let!(:group) { FactoryBot.create(:group, primary_mentor: primary_mentor) }
    let!(:group_member) { FactoryBot.create(:group_member, group: group, user: user, mentor: false) }

    context "when not authenticated" do
      before do
        patch "/api/v1/group/members/#{group_member.id}",
              params: { group_member: { mentor: true } }, as: :json
      end

      it "returns status unauthorized" do
        expect(response).to have_http_status(:unauthorized)
        expect(response.parsed_body).to have_jsonapi_errors
      end
    end

    context "when authenticated as a non-primary-mentor user" do
      before do
        token = get_auth_token(user)
        patch "/api/v1/group/members/#{group_member.id}",
              headers: { Authorization: "Token #{token}" },
              params: { group_member: { mentor: true } }, as: :json
      end

      it "returns status forbidden" do
        expect(response).to have_http_status(:forbidden)
        expect(response.parsed_body).to have_jsonapi_errors
      end
    end

    context "when authenticated as primary mentor" do
      let(:token) { get_auth_token(primary_mentor) }

      it "promotes a member to mentor and returns accepted with serialized member" do
        patch "/api/v1/group/members/#{group_member.id}",
              headers: { Authorization: "Token #{token}" },
              params: { group_member: { mentor: true } }, as: :json

        expect(response).to have_http_status(:accepted)
        expect(group_member.reload.mentor).to be(true)
        expect(response.parsed_body.dig("data", "attributes", "mentor")).to be(true)
      end

      it "demotes a mentor back to member when mentor is false" do
        group_member.update!(mentor: true)

        patch "/api/v1/group/members/#{group_member.id}",
              headers: { Authorization: "Token #{token}" },
              params: { group_member: { mentor: false } }, as: :json

        expect(response).to have_http_status(:accepted)
        expect(group_member.reload.mentor).to be(false)
        expect(response.parsed_body.dig("data", "attributes", "mentor")).to be(false)
      end

      it "returns no_content when mentor param is nil" do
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
