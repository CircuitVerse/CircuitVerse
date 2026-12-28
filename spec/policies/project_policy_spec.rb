# frozen_string_literal: true

require "rails_helper"

describe ProjectPolicy do
  subject { described_class.new(user, project) }

  def permit_all
    expect(subject).to permit(:user_access)
    expect(subject).to permit(:edit_access)
    expect(subject).to permit(:view_access)
    expect(subject).to permit(:direct_view_access)
    expect(subject).to permit(:create_fork)
    expect(subject).to permit(:author_access)
  end

  before do
    @author = FactoryBot.create(:user)
  end

  context "project is public" do
    let(:project) { FactoryBot.create(:project, author: @author, project_access_type: "Public") }

    context "for author" do
      let(:user) { @author }

      it "permits all" do
        permit_all
      end

      it { is_expected.not_to permit(:can_feature) }
    end

    context "for a visitor" do
      let(:user) { FactoryBot.create(:user) }

      it { is_expected.to permit(:view_access) }
      it { is_expected.to permit(:direct_view_access) }
      it { is_expected.to permit(:create_fork) }
      it { is_expected.to permit(:embed) }
      it { is_expected.not_to permit(:author_access) }
      it { is_expected.not_to permit(:user_access) }

      it "raises error for edit access" do
        check_auth_exception(subject, :edit_access)
      end
    end

    context "for admin" do
      let(:user) { FactoryBot.create(:user, admin: true) }

      it { is_expected.to permit(:can_feature) }
    end
  end

  context "project is assignment" do
    let(:user) { FactoryBot.create(:user) }
    let(:project) do
      FactoryBot.create(:project, author: @author, assignment: @assignment, project_access_type: "Private")
    end

    before do
      primary_mentor = FactoryBot.create(:user)
      @group = FactoryBot.create(:group, primary_mentor: primary_mentor)
      @assignment = FactoryBot.create(:assignment, group: @group)
    end

    it { is_expected.not_to permit(:create_fork) }

    context "when the group belongs to an organization" do
      before do
        @organization = FactoryBot.create(:organization)
        @group.update!(organization: @organization)
      end

      context "for an organization admin" do
        let(:user) do
          admin_user = FactoryBot.create(:user)
          FactoryBot.create(:organization_member, organization: @organization, user: admin_user, role: :admin)
          admin_user
        end

        it { is_expected.to permit(:read_access) }
        it { is_expected.to permit(:check_read_access) }
        it { is_expected.not_to permit(:check_view_access) }

        it "raises error for write-coupled view access and edit access" do
          check_auth_exception(subject, :view_access)
          check_auth_exception(subject, :edit_access)
        end
      end

      context "for the group's primary mentor" do
        let(:user) { @group.primary_mentor }

        it { is_expected.to permit(:read_access) }
        it { is_expected.to permit(:view_access) }
      end

      context "for an assigned group mentor" do
        let(:user) do
          mentor_user = FactoryBot.create(:user)
          FactoryBot.create(:group_member, group: @group, user: mentor_user, mentor: true)
          mentor_user
        end

        it { is_expected.to permit(:read_access) }
        it { is_expected.to permit(:view_access) }
      end

      context "for a plain organization member" do
        let(:user) do
          member_user = FactoryBot.create(:user)
          FactoryBot.create(:organization_member, organization: @organization, user: member_user, role: :member)
          member_user
        end

        it "raises error for read access and view access" do
          check_auth_exception(subject, :read_access)
          check_auth_exception(subject, :view_access)
        end
      end

      context "for an unassigned organization mentor" do
        let(:user) do
          other_mentor = FactoryBot.create(:user)
          FactoryBot.create(:organization_member, organization: @organization, user: other_mentor, role: :mentor)
          other_mentor
        end

        it "raises error for read access and view access" do
          check_auth_exception(subject, :read_access)
          check_auth_exception(subject, :view_access)
        end
      end

      context "for an admin of a different organization" do
        let(:user) do
          other_org = FactoryBot.create(:organization)
          other_admin = FactoryBot.create(:user)
          FactoryBot.create(:organization_member, organization: other_org, user: other_admin, role: :admin)
          other_admin
        end

        it "raises error for read access and view access" do
          check_auth_exception(subject, :read_access)
          check_auth_exception(subject, :view_access)
        end
      end
    end
  end

  context "project is assignment submission" do
    let(:user) { FactoryBot.create(:user) }
    let(:project) { FactoryBot.create(:project, author: user) }

    before do
      project.project_submission = true
    end

    it { is_expected.to permit(:view_access) }

    it "raises error for edit access" do
      check_auth_exception(subject, :edit_access)
    end
  end

  context "project is private" do
    let(:project) { FactoryBot.create(:project, author: @author, project_access_type: "Private") }

    context "for author" do
      let(:user) { @author }

      it "permits all" do
        permit_all
      end
    end

    context "for admin" do
      let(:user) { FactoryBot.create(:user, admin: true) }

      it { is_expected.not_to permit(:can_feature) }
    end

    context "for a visitor" do
      let(:user) { FactoryBot.create(:user) }

      it "raises error" do
        check_auth_exception(subject, :edit_access)
        check_auth_exception(subject, :view_access)
        check_auth_exception(subject, :direct_view_access)
        check_auth_exception(subject, :embed)
      end
    end
  end
end
