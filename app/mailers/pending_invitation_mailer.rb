# frozen_string_literal: true

class PendingInvitationMailer < ApplicationMailer
  def new_pending_email(pending_invitation)
    @group = pending_invitation.group
    @organization = pending_invitation.organization
    @role = OrganizationMember.roles.key(pending_invitation.role) || "member" if @organization.present?
    @email = pending_invitation.email

    subject = if @group.present?
      "Added to a group in CircuitVerse "
    elsif @organization.present?
      "Invited to #{@organization.name} on CircuitVerse"
    else
      "Invited to CircuitVerse"
    end

    mail(to: [@email], subject: subject)
  end
end
