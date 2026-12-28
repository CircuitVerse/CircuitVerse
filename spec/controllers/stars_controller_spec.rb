# frozen_string_literal: true

require "rails_helper"

describe StarsController, type: :request do
  before do
    @user = FactoryBot.create(:user)
    @project = FactoryBot.create(:project, :public, author: FactoryBot.create(:user))
    sign_in @user
  end

  describe "#create" do
    context "when user is authenticated" do
      it "creates a star for the current user" do
        expect do
          post stars_path, params: { star: { project_id: @project.id } }
        end.to change(Star, :count).by(1)
        expect(Star.last.user_id).to eq(@user.id)
      end

      it "ignores user_id param" do
        other_user = FactoryBot.create(:user)
        expect do
          post stars_path, params: { star: { user_id: other_user.id, project_id: @project.id } }
        end.to change(Star, :count).by(1)

        expect(Star.last.user_id).to eq(@user.id)
        expect(Star.last.user_id).not_to eq(other_user.id)
      end
    end

    context "when project is private and user has no view access" do
      it "does not create a star" do
        private_project = FactoryBot.create(:project, author: FactoryBot.create(:user))
        expect do
          post stars_path, params: { star: { project_id: private_project.id } }
        end.not_to change(Star, :count)
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when project is a private organization assignment submission" do
      let(:organization) { FactoryBot.create(:organization) }
      let(:primary_mentor) { FactoryBot.create(:user) }
      let(:group) { FactoryBot.create(:group, organization: organization, primary_mentor: primary_mentor) }
      let(:assignment) { FactoryBot.create(:assignment, group: group) }
      let(:submission) do
        FactoryBot.create(:project, author: FactoryBot.create(:user), assignment: assignment,
                                    project_access_type: "Private")
      end

      it "forbids an organization-only admin from starring the submission" do
        org_admin = FactoryBot.create(:user)
        FactoryBot.create(:organization_member, organization: organization, user: org_admin, role: :admin)
        sign_in org_admin

        expect do
          post stars_path, params: { star: { project_id: submission.id } }
        end.not_to change(Star, :count)
        expect(response).to have_http_status(:forbidden)
      end

      it "allows an authorized group mentor to star the submission" do
        sign_in primary_mentor

        expect do
          post stars_path, params: { star: { project_id: submission.id } }
        end.to change(Star, :count).by(1)
        expect(response).to have_http_status(:ok)
      end
    end

    context "when user is not authenticated" do
      it "requires authentication" do
        sign_out @user
        post stars_path, params: { star: { project_id: @project.id } }
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end

  describe "#destroy" do
    context "when user owns the star" do
      before do
        @star = FactoryBot.create(:star, project: @project, user: @user)
      end

      it "destroys the star" do
        expect do
          delete star_path(@star)
        end.to change(Star, :count).by(-1)
      end
    end

    context "when user does not own the star" do
      before do
        other_user = FactoryBot.create(:user)
        @other_star = FactoryBot.create(:star, project: @project, user: other_user)
      end

      it "returns not found and does not delete the star" do
        expect do
          delete star_path(@other_star)
        end.not_to change(Star, :count)
        expect(response).to have_http_status(:not_found)
      end
    end

    context "when user is not authenticated" do
      before do
        @star = FactoryBot.create(:star, project: @project, user: @user)
      end

      it "requires authentication" do
        sign_out @user
        delete star_path(@star)
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end
end
