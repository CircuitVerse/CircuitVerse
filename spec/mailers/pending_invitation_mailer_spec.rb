# frozen_string_literal: true

require "rails_helper"

RSpec.describe PendingInvitationMailer, type: :mailer do
  before do
    @group = FactoryBot.create(:group, primary_mentor: FactoryBot.create(:user), name: "Test group")
    @pending_invitation = FactoryBot.create(:pending_invitation, group: @group)
  end

  describe "#new_pending_email" do
    context "for a group invitation" do
      let(:mail) { described_class.new_pending_email(@pending_invitation) }

      it "sends group pending invitation mail" do
        expect(mail.to).to eq([@pending_invitation.email])
        expect(mail.subject).to eq("Added to a group in CircuitVerse ")
        expect(mail.body.encoded).to include(@group.name)
      end
    end

    context "for an organization invitation" do
      let(:organization) { FactoryBot.create(:organization, name: "Test Organization") }
      let(:org_invitation) do
        FactoryBot.create(
          :pending_invitation,
          group: nil,
          organization: organization,
          role: OrganizationMember.roles[:mentor]
        )
      end
      let(:mail) { described_class.new_pending_email(org_invitation) }

      it "sends organization pending invitation mail with role without raising" do
        expect(mail.to).to eq([org_invitation.email])
        expect(mail.subject).to eq("Invited to #{organization.name} on CircuitVerse")
        expect(mail.body.encoded).to include(organization.name)
        expect(mail.body.encoded).to include("mentor")
      end

      it "defaults to member when role is nil" do
        org_invitation.update!(role: nil)
        expect(mail.body.encoded).to include("member")
      end
    end
  end
end
