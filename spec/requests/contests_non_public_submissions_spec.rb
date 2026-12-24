# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Contest submissions of non-public projects", type: :request do
  let(:contest)          { create(:contest, :live) }
  let(:author)           { create(:user) }
  let!(:public_project)  { create(:project, :public, author: author) }
  let!(:private_project) { create(:project, author: author) }

  context "when submitting" do
    before { sign_in author }

    it "lists only public projects on the submission form" do
      get new_contest_submission_path(contest)

      expect(response.body).to include("submission_project_id_#{public_project.id}")
      expect(response.body).not_to include("submission_project_id_#{private_project.id}")
    end

    it "rejects a private project" do
      expect do
        post contest_submissions_path(contest),
             params: { submission: { project_id: private_project.id } }
      end.not_to change(Submission, :count)

      expect(response).to redirect_to(contest_path(contest))
      expect(flash[:alert]).to eq("Only public projects can be submitted.")
    end
  end

  context "when an entry's project is made private after submitting" do
    let!(:hidden)  { create(:submission, contest: contest, project: public_project, user: author) }
    let!(:visible) { create(:submission, contest: contest, project: create(:project, :public)) }

    before do
      public_project.update!(project_access_type: "Private")
      sign_in create(:user)
    end

    it "hides the entry from other users on the contest page and leaderboard" do
      get contest_path(contest)
      expect(response.body).to include("data-project-id=\"#{visible.project_id}\"")
      expect(response.body).not_to include("data-project-id=\"#{hidden.project_id}\"")

      get leaderboard_contest_path(contest)
      expect(response.body).to include(user_project_path(visible.project.author, visible.project))
      expect(response.body).not_to include(user_project_path(author, public_project))
    end

    it "does not count a vote for it" do
      expect do
        post contest_submission_votes_path(contest, hidden)
      end.not_to change(SubmissionVote, :count)

      expect(response).to redirect_to(contest_path(contest))
      expect(flash[:alert]).to eq("This entry is no longer public.")
    end
  end
end
