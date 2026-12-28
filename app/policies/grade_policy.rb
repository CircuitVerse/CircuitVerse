# frozen_string_literal: true

class GradePolicy < ApplicationPolicy
  attr_reader :user, :grade

  def initialize(user, grade)
    super
    @user = user
    @grade = grade
  end

  def mentor?
    grade.assignment&.group&.primary_mentor_id == user.id \
    || grade.assignment&.group&.group_members&.exists?(user_id: user.id, mentor: true) \
    || user.admin? \
    || org_manage?
  end

  private

    def org_manage?
      group = grade.assignment&.group
      return false unless group&.organization

      OrganizationGroupPolicy.new(user, group).manage_assignments?
    end
end
