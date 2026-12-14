# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Rack::Attack", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:app) do
    Rack::Lint.new(
      Rack::Attack.new(
        Rack::Lint.new(->(_env) { [200, { "content-type" => "text/plain" }, ["OK"]] })
      )
    )
  end
  let(:mock_request) { Rack::MockRequest.new(app) }

  around do |example|
    previous_enabled = Rack::Attack.enabled
    previous_store = Rack::Attack.cache.store
    Rack::Attack.enabled = true
    Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new
    freeze_time { example.run }
  ensure
    Rack::Attack.enabled = previous_enabled
    Rack::Attack.cache.store = previous_store
  end

  it "excludes /up healthchecks from sitewide IP throttling" do
    305.times do
      response = mock_request.get("/up", "REMOTE_ADDR" => "1.2.3.4")
      expect(response.status).to eq(200)
    end
  end

  it "throttles signups including format variants and returns lowercase Rack headers" do
    10.times do
      response = mock_request.post("/users", "REMOTE_ADDR" => "1.2.3.5")
      expect(response.status).to eq(200)
    end

    throttled = mock_request.post("/users.json", "REMOTE_ADDR" => "1.2.3.5")
    expect(throttled.status).to eq(429)
    expect(throttled.headers["content-type"]).to eq("text/plain")
    expect(throttled.headers["retry-after"].to_i).to be > 0
  end

  it "does not apply signup throttle to unrelated user paths" do
    12.times do
      response = mock_request.post("/users/profile", "REMOTE_ADDR" => "1.2.3.9")
      expect(response.status).to eq(200)
    end
  end

  it "throttles API signups including format variants by IP" do
    10.times do
      response = mock_request.post("/api/v1/auth/signup", "REMOTE_ADDR" => "1.2.3.6")
      expect(response.status).to eq(200)
    end

    throttled = mock_request.post("/api/v1/auth/signup.json", "REMOTE_ADDR" => "1.2.3.6")
    expect(throttled.status).to eq(429)
  end

  it "throttles web and API verilog compilation endpoints including format variants" do
    20.times do
      response = mock_request.post("/simulator/verilogcv.json", "REMOTE_ADDR" => "1.2.3.7")
      expect(response.status).to eq(200)
    end

    expect(mock_request.post("/simulator/verilogcv", "REMOTE_ADDR" => "1.2.3.7").status).to eq(429)
    expect(mock_request.post("/api/v1/simulator/verilogcv.json", "REMOTE_ADDR" => "1.2.3.7").status).to eq(429)
  end

  it "does not apply verilog compilation throttle to unrelated simulator paths" do
    21.times do
      response = mock_request.post("/simulator/1", "REMOTE_ADDR" => "1.2.3.10")
      expect(response.status).to eq(200)
    end
  end

  it "does not crash when user param is a string on login" do
    response = mock_request.post("/users/sign_in", params: { user: "not_a_hash" }, "REMOTE_ADDR" => "1.2.3.8")
    expect(response.status).to eq(200)
  end
end
