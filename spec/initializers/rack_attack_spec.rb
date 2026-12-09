# frozen_string_literal: true

require "rails_helper"

RSpec.describe Rack::Attack do
  def build_request(path, body:, content_type: "application/json", method: "POST")
    env = Rack::MockRequest.env_for(
      path,
      method: method,
      input: body,
      "CONTENT_TYPE" => content_type
    )
    described_class::Request.new(env)
  end

  describe "#json_params" do
    it "parses a valid JSON object and rewinds rack.input" do
      req = build_request("/api/v1/auth/login", body: '{"email":"User@Example.com","password":"secret"}')

      expect(req.json_params).to eq("email" => "User@Example.com", "password" => "secret")
      expect(req.env["rack.input"].read).to eq('{"email":"User@Example.com","password":"secret"}')
    end

    it "returns an empty hash and rewinds rack.input for form-encoded bodies" do
      req = build_request(
        "/api/v1/auth/login",
        body: "email=User@Example.com&password=secret",
        content_type: "application/x-www-form-urlencoded"
      )

      expect(req.json_params).to eq({})
      expect(req.env["rack.input"].read).to eq("email=User@Example.com&password=secret")
    end

    it "returns an empty hash for non-object JSON payloads such as arrays" do
      req = build_request("/api/v1/auth/login", body: "[]")

      expect(req.json_params).to eq({})
    end

    it "returns an empty hash for an empty body" do
      req = build_request("/api/v1/auth/login", body: "")

      expect(req.json_params).to eq({})
    end

    it "returns an empty hash for malformed JSON" do
      req = build_request("/api/v1/auth/login", body: "{invalid")

      expect(req.json_params).to eq({})
    end
  end

  describe "throttle api logins by email" do
    let(:throttle_block) { described_class.throttles["throttle api logins by email"].block }

    it "extracts downcased email from a JSON object body" do
      req = build_request("/api/v1/auth/login", body: '{"email":"User@Example.com","password":"x"}')

      expect(throttle_block.call(req)).to eq("user@example.com")
    end

    it "extracts downcased email from a form-encoded body" do
      req = build_request(
        "/api/v1/auth/login",
        body: "email=User@Example.com&password=x",
        content_type: "application/x-www-form-urlencoded"
      )

      expect(throttle_block.call(req)).to eq("user@example.com")
    end

    it "returns nil without raising for a JSON array body" do
      req = build_request("/api/v1/auth/login", body: "[]")

      expect(throttle_block.call(req)).to be_nil
    end
  end

  describe "throttle api password resets by email" do
    let(:throttle_block) { described_class.throttles["throttle api password resets by email"].block }

    it "extracts downcased email from a JSON object body" do
      req = build_request("/api/v1/password/forgot", body: '{"email":"User@Example.com"}')

      expect(throttle_block.call(req)).to eq("user@example.com")
    end

    it "extracts downcased email from a form-encoded body" do
      req = build_request(
        "/api/v1/password/forgot",
        body: "email=User@Example.com",
        content_type: "application/x-www-form-urlencoded"
      )

      expect(throttle_block.call(req)).to eq("user@example.com")
    end

    it "returns nil without raising for a JSON array body" do
      req = build_request("/api/v1/password/forgot", body: "[]")

      expect(throttle_block.call(req)).to be_nil
    end
  end
end
