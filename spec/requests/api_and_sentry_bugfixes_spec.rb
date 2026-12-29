# frozen_string_literal: true

require "rails_helper"

RSpec.describe "API and Sentry Bugfix Regressions", type: :request do
  let(:author) { create(:user, confirmed_at: Time.current) }
  let(:token) { JsonWebToken.encode(user_id: author.id, username: author.name, email: author.email) }
  let!(:project) { create(:project, author: author, name: "Original") }

  it "strips script tags on PATCH /api/v1/projects/:id without duplicate update" do
    patch "/api/v1/projects/#{project.id}",
          headers: { "Authorization" => "Token #{token}" },
          params: { project: { name: "<script>alert(1)</script>CleanName" } }
    expect(response).to have_http_status(:accepted)
    expect(project.reload.name).to eq("alert(1)CleanName")
  end

  it "handles omitted and non-string image params on POST /api/v1/projects" do
    post "/api/v1/projects",
         headers: { "Authorization" => "Token #{token}" },
         params: { name: "NoImageCircuit", data: '{"scopes":[]}' }
    expect(response).to have_http_status(:created)

    post "/api/v1/projects",
         headers: { "Authorization" => "Token #{token}" },
         params: { name: "ArrayImageCircuit", data: '{"scopes":[]}', image: ["not-a-string"] }
    expect(response).to have_http_status(:created)
  end

  it "closes expired reopening assignments on GET /groups/:id" do
    sign_in author
    group = create(:group, primary_mentor: author)
    expired = create(:assignment, group: group, status: "reopening", deadline: 1.hour.ago)
    get group_path(group)
    expect(response).to have_http_status(:ok)
    expect(expired.reload.status).to eq("closed")
  end
end
