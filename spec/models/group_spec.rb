# frozen_string_literal: true

require "rails_helper"

RSpec.describe Group, type: :model do
  before do
    @primary_mentor = FactoryBot.create(:user)
  end

  describe "associations" do
    it { is_expected.to belong_to(:primary_mentor) }
    it { is_expected.to have_many(:users) }
    it { is_expected.to have_many(:group_members) }
    it { is_expected.to have_many(:assignments) }
    it { is_expected.to have_many(:pending_invitations) }
  end

  describe "callbacks" do
    it "calls respective callbacks" do
      expect_any_instance_of(described_class).to receive(:send_creation_mail)
      FactoryBot.create(:group, primary_mentor: @primary_mentor)
    end
  end

  describe "public methods" do
    it "sends group creation mail" do
      group = FactoryBot.create(:group, primary_mentor: @primary_mentor)
      expect do
        group.send_creation_mail
      end.to have_enqueued_job.on_queue("mailers")
    end

    it "reset the group_token and update expiration date" do
      group = FactoryBot.create(:group, primary_mentor: @primary_mentor)
      expect do
        group.reset_group_token
      end.to change(group, :group_token)
        .and change(group, :token_expires_at)
    end
  end

  describe "#add_member_to_organization" do
    let(:organization) { FactoryBot.create(:organization) }
    let(:group) { FactoryBot.create(:group, primary_mentor: @primary_mentor, organization: organization) }
    let(:user) { FactoryBot.create(:user) }

    it "keeps the existing membership when a concurrent request adds the user first" do
      membership = FactoryBot.create(:organization_member, organization: organization, user: user, role: :mentor)
      lookups = 0
      # The first lookup misses, as if the membership was committed right after it
      allow(group.organization.organization_members).to receive(:find_by).and_wrap_original do |find_by, *args|
        lookups += 1
        find_by.call(*args) if lookups > 1
      end

      expect(group.add_member_to_organization(user)).to eq(membership)
      expect(organization.organization_members.where(user: user).pluck(:role)).to eq(["mentor"])
    end

    it "raises when the membership is invalid for another reason" do
      expect { group.add_member_to_organization(nil) }.to raise_error(ActiveRecord::RecordInvalid)
    end
  end
end
