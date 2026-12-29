# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Admin::ContestsController#index", type: :request do
  it "renders successfully for admins" do
    admin = create(:user, admin: true)
    sign_in admin

    get admin_contests_path

    expect(response).to have_http_status(:ok)
  end

  it "targets per-contest close and update modals for live contests" do
    admin = create(:user, admin: true)
    contest = create(:contest, status: :live)
    sign_in admin

    get admin_contests_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include(%(data-bs-target="#close-contest-confirmation-modal-#{contest.id}"))
    expect(response.body).to include(%(id="close-contest-confirmation-modal-#{contest.id}"))
    expect(response.body).to include(%(data-bs-target="#update-contest-modal-#{contest.id}"))
    expect(response.body).to include(%(id="update-contest-modal-#{contest.id}"))
  end

  it "renders alert messages after a failed deadline update" do
    admin = create(:user, admin: true)
    contest = create(:contest, status: :live)
    sign_in admin

    patch admin_contest_path(contest), params: { contest: { deadline: 1.hour.ago.strftime("%Y-%m-%dT%H:%M") } }

    expect(response).to redirect_to(admin_contests_path)
    follow_redirect!
    expect(response.body).to include("alert-danger")
    expect(response.body).to include(I18n.t("admin.contests.update.deadline_in_future"))
  end
end
