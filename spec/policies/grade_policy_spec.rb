# frozen_string_literal: true

require "rails_helper"

describe GradePolicy do
  subject { described_class.new(user, grade) }

  before do
    @primary_mentor = FactoryBot.create(:user)
    @group = FactoryBot.create(:group, primary_mentor: @primary_mentor)
    @assignment = FactoryBot.create(:assignment, group: @group, grading_scale: :letter,
                                                 grades_finalized: false)
    @assignment_project = FactoryBot.create(:project, assignment: @assignment,
                                                      author: FactoryBot.create(:user))
    @grade = FactoryBot.create(:grade, project: @assignment_project, grader: @primary_mentor,
                                       grade: "A", assignment: @assignment)
  end

  let(:grade) { @grade }

  context "when the user is primary_mentor and grades have not been finalized" do
    let(:user) { @primary_mentor }

    it { is_expected.to permit(:mentor) }
  end

  context "when the user is a mentor" do
    before do
      @mentor = FactoryBot.create(:user)
      FactoryBot.create(:group_member, group: @group, user: @mentor, mentor: true)
    end

    let(:user) { @mentor }

    it { is_expected.to permit(:mentor) }
  end

  # context "user is mentor but grades have been finalized" do
  #   let(:user) { @mentor }

  #   before do
  #     @assignment.grades_finalized = true
  #     @assignment.save
  #   end

  #   it { should_not permit(:mentor) }
  # end

  context "when the user is random" do
    let(:user) { FactoryBot.create(:user) }

    it { is_expected.not_to permit(:mentor) }
  end

  context "when the user is a site admin" do
    let(:user) { FactoryBot.create(:user, admin: true) }

    it { is_expected.to permit(:mentor) }
  end

  context "when the group belongs to an organization" do
    before do
      @organization = FactoryBot.create(:organization)
      @group.update!(organization: @organization)
    end

    context "when the user is an organization admin" do
      let(:user) do
        admin_user = FactoryBot.create(:user)
        FactoryBot.create(:organization_member, organization: @organization, user: admin_user, role: :admin)
        admin_user
      end

      it { is_expected.to permit(:mentor) }
    end

    context "when the user is a plain organization member" do
      let(:user) do
        member_user = FactoryBot.create(:user)
        FactoryBot.create(:organization_member, organization: @organization, user: member_user, role: :member)
        member_user
      end

      it { is_expected.not_to permit(:mentor) }
    end

    context "when the user is an unassigned organization mentor" do
      let(:user) do
        other_mentor = FactoryBot.create(:user)
        FactoryBot.create(:organization_member, organization: @organization, user: other_mentor, role: :mentor)
        other_mentor
      end

      it { is_expected.not_to permit(:mentor) }
    end

    context "when the user is an admin of a different organization" do
      let(:user) do
        other_org = FactoryBot.create(:organization)
        other_admin = FactoryBot.create(:user)
        FactoryBot.create(:organization_member, organization: other_org, user: other_admin, role: :admin)
        other_admin
      end

      it { is_expected.not_to permit(:mentor) }
    end
  end
end
