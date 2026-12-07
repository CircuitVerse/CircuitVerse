# frozen_string_literal: true

require "rails_helper"

RSpec.describe "User routes", type: :request do
  let(:user) { FactoryBot.create(:user) }
  let(:project) { FactoryBot.create(:project, author: user, project_access_type: "Public") }

  it "does not route to missing UsersController actions" do
    expect { get "/users" }.to raise_error(ActionController::RoutingError)
    expect { get "/users/#{user.id}/edit" }.to raise_error(ActionController::RoutingError)
    expect { patch "/users/#{user.id}" }.to raise_error(ActionController::RoutingError)
    expect { put "/users/#{user.id}" }.to raise_error(ActionController::RoutingError)
    expect { delete "/users/#{user.id}" }.to raise_error(ActionController::RoutingError)
  end

  it "returns not found instead of MissingController for /users/new" do
    get "/users/new"
    expect(response).to have_http_status(:not_found)
  end

  it "keeps user_path and user_projects_path routing to Users::CircuitverseController" do
    get user_path(user)
    expect(response).to have_http_status(:ok)

    get user_projects_path(user)
    expect(response).to have_http_status(:ok)
  end

  it "keeps nested user project routes and Devise routes working" do
    get user_project_path(user, project)
    expect(response).to have_http_status(:ok)

    get new_user_session_path
    expect(response).to have_http_status(:ok)

    get "/users/edit"
    expect(response).to redirect_to("/")
  end
end
