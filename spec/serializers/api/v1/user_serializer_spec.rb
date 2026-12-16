# frozen_string_literal: true

require "rails_helper"

RSpec.describe Api::V1::UserSerializer do
  let(:admin) { FactoryBot.create(:user, :admin, country: "IN", educational_institute: "MIT") }
  let(:plain) { FactoryBot.create(:user, country: "US", educational_institute: "Caltech") }

  def attributes_for(user, options = {})
    described_class.new(user, options).serializable_hash.dig(:data, :attributes)
  end

  context "with no params (nested serialization, e.g. comment creator/editor)" do
    it "does not crash and hides an admin's private details" do
      attributes = attributes_for(admin)

      expect(attributes[:admin]).to be(true)
      expect(attributes).not_to have_key(:email)
      expect(attributes).not_to have_key(:country)
      expect(attributes).not_to have_key(:educational_institute)
    end

    it "hides a regular user's private details" do
      attributes = attributes_for(plain)

      expect(attributes[:admin]).to be(false)
      expect(attributes).not_to have_key(:email)
      expect(attributes).not_to have_key(:country)
    end

    it "always includes name, locale and profile_picture" do
      attributes = attributes_for(admin)

      expect(attributes[:name]).to eq(admin.name)
      expect(attributes).to have_key(:locale)
      expect(attributes).to have_key(:profile_picture)
    end
  end

  context "with explicit nil params" do
    it "does not crash and fails closed for an admin" do
      expect { attributes_for(admin, params: nil) }.not_to raise_error

      attributes = attributes_for(admin, params: nil)

      expect(attributes[:admin]).to be(true)
      expect(attributes).not_to have_key(:email)
    end
  end

  context "with has_details_access: false (showing another user)" do
    it "hides private details for admins and regular users alike" do
      admin_attributes = attributes_for(admin, params: { has_details_access: false })
      plain_attributes = attributes_for(plain, params: { has_details_access: false })

      expect(admin_attributes).not_to have_key(:email)
      expect(plain_attributes).not_to have_key(:email)
      expect(plain_attributes).not_to have_key(:country)
      expect(plain_attributes).not_to have_key(:educational_institute)
    end
  end

  context "with has_details_access: true (own profile)" do
    it "includes private details for admins and regular users alike" do
      admin_attributes = attributes_for(admin, params: { has_details_access: true })
      plain_attributes = attributes_for(plain, params: { has_details_access: true })

      expect(admin_attributes[:email]).to eq(admin.email)
      expect(plain_attributes[:email]).to eq(plain.email)
      expect(admin_attributes[:country]).to eq("IN")
      expect(plain_attributes[:educational_institute]).to eq("Caltech")
    end
  end

  context "with only_name: true (user/collaborator lists)" do
    it "shows only public fields plus the admin flag" do
      attributes = attributes_for(admin, params: { only_name: true })

      expect(attributes[:admin]).to be(true)
      expect(attributes).not_to have_key(:email)
      expect(attributes).not_to have_key(:subscribed)
      expect(attributes).not_to have_key(:created_at)
    end
  end
end
