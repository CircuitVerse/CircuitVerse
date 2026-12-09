# frozen_string_literal: true

require "rails_helper"

RSpec.describe Rack::Attack do
  def email_key(throttle_name, path, body, content_type)
    env = Rack::MockRequest.env_for(path, method: "POST", input: body, "CONTENT_TYPE" => content_type)
    described_class.throttles.fetch(throttle_name).block.call(Rack::Attack::Request.new(env))
  end

  {
    "throttle api logins by email" => "/api/v1/auth/login",
    "throttle api password resets by email" => "/api/v1/password/forgot"
  }.each do |throttle_name, path|
    describe "#{throttle_name} (#{path})" do
      it "reads the email from a JSON body" do
        expect(email_key(throttle_name, path, '{"email":"User@Example.com"}', "application/json"))
          .to eq("user@example.com")
      end

      it "reads the email from a form-encoded body" do
        expect(email_key(throttle_name, path, "email=User%40Example.com", "application/x-www-form-urlencoded"))
          .to eq("user@example.com")
      end

      it "returns nil for a JSON body that is not an object" do
        expect(email_key(throttle_name, path, "[]", "application/json")).to be_nil
      end

      it "returns nil for malformed JSON" do
        expect(email_key(throttle_name, path, "{bad", "application/json")).to be_nil
      end

      it "uses the query email over a form body email, like Rails params" do
        uri = "#{path}?email=Victim%40x.com"
        expect(email_key(throttle_name, uri, "email=decoy%40x.com", "application/x-www-form-urlencoded"))
          .to eq("victim@x.com")
      end

      it "uses the query email over a JSON body email, like Rails params" do
        uri = "#{path}?email=Victim%40x.com"
        expect(email_key(throttle_name, uri, '{"email":"decoy@x.com"}', "application/json"))
          .to eq("victim@x.com")
      end

      it "returns nil for an array email" do
        uri = "#{path}?email[]=Victim%40x.com&email[]=decoy%40x.com"
        expect(email_key(throttle_name, uri, "", "application/json")).to be_nil
      end

      it "returns nil for a non-string JSON email" do
        expect(email_key(throttle_name, path, '{"email":["Victim@x.com"]}', "application/json")).to be_nil
      end

      it "reads a form body as a form even if it looks like JSON, like Rails" do
        body = '{"email":"decoy@x.com","z":"&email=Victim%40x.com&y="}'
        expect(email_key(throttle_name, path, body, "application/x-www-form-urlencoded"))
          .to eq("victim@x.com")
      end

      it "returns nil without crashing when there is no Content-Type" do
        expect(email_key(throttle_name, path, "{}", nil)).to be_nil
      end

      it "returns nil without crashing for an invalid Content-Type" do
        expect(email_key(throttle_name, path, '{"email":"a@x.com"}', "not a mime type")).to be_nil
      end
    end
  end
end
