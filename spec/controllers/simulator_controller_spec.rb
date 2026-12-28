# frozen_string_literal: true

require "rails_helper"

describe SimulatorController, type: :request do
  before do
    @user = FactoryBot.create(:user)
    @project = FactoryBot.create(:project, author: @user, name: "Test Name",
                                           project_access_type: "Public")
  end

  describe "should create empty project" do
    before do
      sign_in @user
    end

    describe "#create" do
      describe "when Flipper is enabled" do
        context "image is empty" do
          it "creates project with default image" do
            expect_any_instance_of(SimulatorHelper).to receive(:sanitize_data)
            expect do
              post "/simulator/create_data", params: { image: "", name: "Test Name" }
            end.to change(Project, :count).by(1)
            expect(response.status).to eq(302)
            created_project = Project.order(:created_at).last
            expect(created_project.circuit_preview.attached?).to be false
          end
        end

        context "there is image data", :skip_windows do
          it "creates project with its own image file" do
            expect do
              post "/simulator/create_data", params: { image:
                "data:image/jpeg;base64,#{Faker::Alphanumeric.alpha(number: 20)}", name: "Test Name" }
            end.to change(Project, :count).by(1)
            created_project = Project.order(:created_at).last
            expect(created_project.circuit_preview.attached?).to be true
            expect(created_project.circuit_preview.blob.filename.to_s).to start_with("preview_")
          end
        end
      end
    end

    describe "#update" do
      let(:update_params) do
        {
          id: @project.id,
          name: "Updated Name",
          image: ""
        }
      end

      describe "when Flipper is enabled" do
        context "author is signed in" do
          it "updates project" do
            sign_in @user
            expect_any_instance_of(SimulatorHelper).to receive(:sanitize_data)
            post "/simulator/update_data", params: update_params
            @project.reload
            expect(@project.name).to eq("Updated Name")
            expect(response.status).to eq(200)
          end
        end

        context "user other than author is signed in" do
          it "throws project access error" do
            sign_in_random_user
            post "/simulator/update_data", params: update_params
            expect(response.status).to eq(403)
          end
        end
      end
    end

    describe "#edit" do
      context "when author is signed in" do
        it "allows access to edit page" do
          sign_in @user
          get simulator_edit_user_project_path(@user, @project)
          expect(response).to have_http_status(:success)
        end
      end

      context "when collaborator is signed in" do
        it "allows access to edit page" do
          @collaborator = FactoryBot.create(:user)
          FactoryBot.create(:collaboration, project: @project, user: @collaborator)
          sign_in @collaborator
          get simulator_edit_user_project_path(@user, @project)
          expect(response).to have_http_status(:success)
        end
      end

      context "when user other than author is signed in" do
        it "denies access to edit page" do
          sign_in_random_user
          get simulator_edit_user_project_path(@user, @project)
          expect(response.status).to eq(403)
        end
      end
    end

    describe "#embed" do
      context "project is private" do
        before do
          @private = FactoryBot.create(:project, author: @user, project_access_type: "Private")
        end

        it "throws project access error" do
          sign_in_random_user
          get simulator_embed_path(@private)
          check_project_access_error(response)
        end
      end
    end

    describe "#redirect_to_vue_simulator_if_enabled" do
      context "when vuesim is enabled for user and user opens black simualtor" do
        before do
          allow(Flipper).to receive(:enabled?).with(:vuesim, @user).and_return(true)
          get simulator_new_path
        end

        it "renders the vue simulator" do
          expect(response.status).to eq(200)
          expect(response.body).to include("simulator-v0.js")
        end
      end

      context "when vuesim is enabled for user and user tries to edit a circuit" do
        before do
          allow(Flipper).to receive(:enabled?).with(:vuesim, @user).and_return(true)
          get simulator_edit_user_project_path(@user, @project)
        end

        it "renders the vue simulator" do
          expect(response.status).to eq(200)
          expect(response.body).to include("simulator-v0.js")
        end
      end

      context "when vuesim is not enabled for user" do
        before do
          allow(Flipper).to receive(:enabled?).with(:vuesim, @user).and_return(false)
          get simulator_user_project_path(@user, @project)
        end

        it "does not render the vue simulator" do
          expect(response.body).not_to include("simulator-v0.js")
        end
      end
    end
  end

  describe "canonical URL redirection" do
    context "when legacy /simulator/:id is visited" do
      it "redirects permanently to the canonical user project simulator URL" do
        get simulator_path(@project)
        expect(response).to redirect_to(simulator_user_project_path(@user, @project))
        expect(response).to have_http_status(:moved_permanently)
      end

      it "preserves the query string" do
        get "#{simulator_path(@project)}?clock_time=true"
        expect(response.headers["Location"])
          .to end_with("#{simulator_user_project_path(@user, @project)}?clock_time=true")
      end
    end

    context "when legacy /simulator/edit/:id is visited" do
      it "redirects permanently to the canonical edit URL" do
        sign_in @user
        get simulator_edit_path(@project)
        expect(response).to redirect_to(simulator_edit_user_project_path(@user, @project))
        expect(response).to have_http_status(:moved_permanently)
      end
    end

    context "when canonical URLs are visited" do
      it "renders show without redirecting" do
        get simulator_user_project_path(@user, @project)
        expect(response).to have_http_status(:success)
      end

      it "renders edit without redirecting" do
        sign_in @user
        get simulator_edit_user_project_path(@user, @project)
        expect(response).to have_http_status(:success)
      end
    end

    context "when embed URLs are visited" do
      it "renders legacy embed without redirecting" do
        get simulator_embed_path(@project)
        expect(response).to have_http_status(:success)
      end

      it "renders canonical embed without redirecting" do
        get simulator_embed_user_project_path(@user, @project)
        expect(response).to have_http_status(:success)
      end
    end

    context "when previewing a private assignment submission in an organization" do
      let(:organization) { FactoryBot.create(:organization) }
      let(:primary_mentor) { FactoryBot.create(:user) }
      let(:student) { FactoryBot.create(:user) }
      let(:group) { FactoryBot.create(:group, organization: organization, primary_mentor: primary_mentor) }
      let(:assignment) { FactoryBot.create(:assignment, group: group) }
      let(:submission) do
        FactoryBot.create(:project, author: student, assignment: assignment, project_access_type: "Private")
      end

      it "allows an organization admin to view the simulator preview" do
        org_admin = FactoryBot.create(:user)
        FactoryBot.create(:organization_member, organization: organization, user: org_admin, role: :admin)
        sign_in org_admin

        get simulator_user_project_path(student, submission)
        expect(response).to have_http_status(:success)
      end

      it "forbids a plain organization member from viewing the simulator preview" do
        org_member = FactoryBot.create(:user)
        FactoryBot.create(:organization_member, organization: organization, user: org_member, role: :member)
        sign_in org_member

        get simulator_user_project_path(student, submission)
        expect(response).to have_http_status(:forbidden)
      end
    end
  end

  describe "#view_issue_circuit_data" do
    before do
      @issue_circuit_datum = IssueCircuitDatum.create!(data: "issue data")
    end

    context "when user is an admin" do
      before do
        sign_in FactoryBot.create(:user, admin: true)
      end

      it "renders the issue circuit data" do
        get "/simulator/issue_circuit_data/#{@issue_circuit_datum.id}"
        expect(response.status).to eq(200)
        expect(response.body).to eq("issue data")
      end
    end

    context "when user is not an admin" do
      before do
        sign_in @user
      end

      it "returns forbidden" do
        get "/simulator/issue_circuit_data/#{@issue_circuit_datum.id}"
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when user is not signed in" do
      it "returns forbidden" do
        get "/simulator/issue_circuit_data/#{@issue_circuit_datum.id}"
        expect(response).to have_http_status(:forbidden)
      end
    end
  end
end
