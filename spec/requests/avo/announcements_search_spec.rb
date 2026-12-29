# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Avo Announcements search", type: :request do
  let(:admin) { create(:user, admin: true) }

  before do
    sign_in admin
  end

  it "filters announcements by body case-insensitively without ransack" do
    matching = create(:announcement, body: "Welcome to CircuitVerse")
    non_matching = create(:announcement, body: "Scheduled maintenance")

    get "/admin/avo_api/announcements/search", params: { q: "welcome" }

    expect(response).to have_http_status(:ok)
    ids = response.parsed_body.dig("announcements", "results").pluck("_id")
    expect(ids).to include(matching.id.to_s)
    expect(ids).not_to include(non_matching.id.to_s)
  end

  it "escapes SQL LIKE wildcards in the search term" do
    create(:announcement, body: "Plain announcement")

    get "/admin/avo_api/announcements/search", params: { q: "%" }

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.dig("announcements", "results")).to be_empty
  end
end
