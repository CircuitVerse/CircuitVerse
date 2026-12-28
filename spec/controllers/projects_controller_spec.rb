# frozen_string_literal: true

require "rails_helper"

describe ProjectsController, type: :request do
  before do
    @author = FactoryBot.create(:user)
  end

  describe "#show" do
    context "project is public" do
      before do
        @project = FactoryBot.create(:project, author: @author, project_access_type: "Public")
        @visit = FactoryBot.create(:ahoy_visit)
        allow(described_class).to receive(:new).and_wrap_original do |m, *args, **kwargs|
          controller = m.call(*args, **kwargs)
          allow(controller).to receive(:current_visit).and_return(@visit)
          controller
        end
      end

      context "new visit" do
        it "shows project and increases views" do
          expect do
            get user_project_path(@author, @project)
            @project.reload
          end.to change { @project.view }.by(1)

          expect(response.body).to include(@project.name)
        end
      end

      context "event for visit already exists" do
        before do
          FactoryBot.create(:ahoy_event, visit: @visit, name: "Visited project #{@project.id}")
        end

        it "does not increase view" do
          expect do
            get user_project_path(@author, @project)
            @project.reload
          end.not_to(change { @project.view })
        end
      end
    end

    context "project is not public" do
      before do
        @project = FactoryBot.create(:project, author: @author, project_access_type: "Private")
      end

      it "throws project access error" do
        sign_in_random_user
        get user_project_path(@author, @project)
        check_project_access_error(response)
      end
    end

    context "when project is a private organization assignment submission" do
      let(:organization) { FactoryBot.create(:organization) }
      let(:primary_mentor) { FactoryBot.create(:user) }
      let(:group) { FactoryBot.create(:group, organization: organization, primary_mentor: primary_mentor) }
      let(:assignment) { FactoryBot.create(:assignment, group: group) }
      let(:submission) do
        FactoryBot.create(:project, author: @author, assignment: assignment, project_access_type: "Private")
      end

      it "allows an organization admin to view the submission" do
        org_admin = FactoryBot.create(:user)
        FactoryBot.create(:organization_member, organization: organization, user: org_admin, role: :admin)
        sign_in org_admin

        get user_project_path(@author, submission)
        expect(response).to have_http_status(:success)
      end

      it "forbids a plain organization member from viewing the submission" do
        org_member = FactoryBot.create(:user)
        FactoryBot.create(:organization_member, organization: organization, user: org_member, role: :member)
        sign_in org_member

        get user_project_path(@author, submission)
        check_project_access_error(response)
      end
    end
  end

  describe "#change_stars" do
    before do
      @user = sign_in_random_user
      @project = FactoryBot.create(:project, author: @author, project_access_type: "Public")
    end

    context "project is private and user has no view access" do
      before do
        @private_project = FactoryBot.create(:project, author: @author, project_access_type: "Private")
      end

      it "does not create a star" do
        expect do
          post change_stars_path(@private_project), xhr: true
        end.not_to change(Star, :count)
        check_project_access_error(response)
      end
    end

    context "when project is a private organization assignment submission" do
      let(:organization) { FactoryBot.create(:organization) }
      let(:primary_mentor) { FactoryBot.create(:user) }
      let(:group) { FactoryBot.create(:group, organization: organization, primary_mentor: primary_mentor) }
      let(:assignment) { FactoryBot.create(:assignment, group: group) }
      let(:submission) do
        FactoryBot.create(:project, author: @author, assignment: assignment, project_access_type: "Private")
      end

      it "forbids an organization admin from starring via change_stars" do
        org_admin = FactoryBot.create(:user)
        FactoryBot.create(:organization_member, organization: organization, user: org_admin, role: :admin)
        sign_in org_admin

        expect do
          post change_stars_path(submission), xhr: true
        end.not_to change(Star, :count)
        check_project_access_error(response)
      end

      it "retains starring access for the group's primary mentor" do
        sign_in primary_mentor

        expect do
          post change_stars_path(submission), xhr: true
        end.to change(Star, :count).by(1)
      end
    end

    context "user has not already starred" do
      it "creates a star" do
        expect do
          post change_stars_path(@project), xhr: true
        end.to change(Star, :count).by(1)
      end
    end

    context "star notification" do
      it "notify author" do
        post change_stars_path(@project), xhr: true
        expect(@author.noticed_notifications.count).to eq(1)
      end
    end

    context "user has already starred" do
      before do
        FactoryBot.create(:star, project: @project, user: @user)
      end

      it "deletes the star" do
        expect do
          post change_stars_path(@project), xhr: true
        end.to change(Star, :count).by(-1)
      end
    end
  end

  describe "#create_fork" do
    before do
      @user = sign_in_random_user
      @project = FactoryBot.create(:project, author: @author, project_access_type: "Public")
    end

    context "project is not an assignment" do
      it "creates a fork" do
        expect do
          post create_fork_project_path(@project)
          @user.reload
        end.to change { @user.projects.count }.by(1)
        expect(@user.projects.order(:created_at).last.forked_project_id).to eq(@project.id)
      end
    end

    context "fork notification" do
      it "notify author" do
        post change_stars_path(@project), xhr: true
        expect(@author.noticed_notifications.count).to eq(1)
      end
    end

    context "project is an assignment" do
      before do
        group = FactoryBot.create(:group, primary_mentor: FactoryBot.create(:user))
        assignment = FactoryBot.create(:assignment, group: group)
        @assignment_project = FactoryBot.create(:project, author: @author, assignment: assignment)
      end

      it "throws error" do
        post create_fork_project_path(@assignment_project)
        check_project_access_error(response)
      end
    end

    describe "#create" do
      before do
        @user = sign_in_random_user
      end

      let(:create_params) do
        {
          project: {
            name: "Test Project",
            project_access_type: "Public"
          }
        }
      end

      it "creates project" do
        expect do
          post "/users/#{@user.id}/projects", params: create_params
        end.to change(Project, :count).by(1)

        project = Project.order(:created_at).last
        expect(project.name).to eq("Test Project")
        expect(project.project_access_type).to eq("Public")
      end
    end

    describe "#update" do
      let(:update_params) do
        {
          project: {
            name: "Updated Name"
          }
        }
      end

      before do
        @project = FactoryBot.create(:project, author: @author, name: "Test Name")
      end

      context "author is signed in" do
        before do
          sign_in @author
        end

        it "updates project" do
          put user_project_path(@author, @project), params: update_params
          @project.reload
          expect(@project.name).to eq("Updated Name")
        end
      end

      context "user other than author is singed in" do
        it "throws project access error" do
          sign_in_random_user
          put user_project_path(@author, @project), params: update_params
          check_project_access_error(response)
        end
      end
    end

    describe "#destroy" do
      before do
        @project = FactoryBot.create(:project, author: @author)
      end

      context "author is signed in" do
        it "destroys project" do
          sign_in @author
          expect do
            delete user_project_path(@author, @project)
          end.to change(Project, :count).by(-1)
        end
      end

      context "user other that author is signed in" do
        it "throws project access error" do
          sign_in_random_user
          delete user_project_path(@author, @project)
          check_project_access_error(response)
        end
      end
    end
  end
end
