# frozen_string_literal: true

require "rails_helper"

RSpec.describe Api::V1::GroupMembersController, "#index", type: :request do
  describe "list all groups members" do
    let!(:primary_mentor) { FactoryBot.create(:user) }
    let!(:group) { FactoryBot.create(:group, primary_mentor: primary_mentor) }

    context "when not authenticated" do
      before do
        get "/api/v1/groups/#{group.id}/members", as: :json
      end

      it "returns status unauthorized" do
        expect(response).to have_http_status(:unauthorized)
        expect(response.parsed_body).to have_jsonapi_errors
      end
    end

    context "when authenticated as primary_mentor and has group members" do
      before do
        # create 3 groups members for the defined group
        3.times do
          FactoryBot.create(:group_member, group: group, user: FactoryBot.create(:user))
        end
        token = get_auth_token(primary_mentor)
        get "/api/v1/groups/#{group.id}/members",
            headers: { Authorization: "Token #{token}" }, as: :json
      end

      it "returns all groups members" do
        expect(response).to have_http_status(:ok)
        expect(response).to match_response_schema("group_members")
        expect(response.parsed_body["data"].length).to eq(3)
      end
    end

    # Known leak outside the UserSerializer fix: Api::V1::GroupMemberSerializer
    # unconditionally exposes each member's email. Enable this example as
    # part of the separate GroupMemberSerializer issue.
    context "when listing members", skip: "GroupMemberSerializer still exposes member email - separate issue" do
      before do
        FactoryBot.create(:group_member, group: group, user: FactoryBot.create(:user))
        token = get_auth_token(primary_mentor)
        get "/api/v1/groups/#{group.id}/members",
            headers: { Authorization: "Token #{token}" }, as: :json
      end

      it "does not leak members' emails" do
        attributes = response.parsed_body["data"].first["attributes"]

        expect(attributes).not_to have_key("email")
      end
    end
  end
end
