# frozen_string_literal: true

class AssignmentPolicy < ApplicationPolicy
  attr_reader :user, :assignment

  def initialize(user, assignment)
    super
    @user = user
    @assignment = assignment
  end

  def show?
    assignment.group.primary_mentor_id == user.id || user.groups.exists?(id: assignment.group.id) \
    || user.admin? ||
      org_manage? ||
      user.collaborated_projects.exists?(assignment_id: assignment.id)
  end

  # "admin" here means the group's primary mentor or a site admin.
  def admin_access?
    (assignment.group&.primary_mentor_id == user.id) || user.admin? || org_manage?
  end

  def mentor_access?
    assignment.group&.group_members&.exists?(user_id: user.id, mentor: true) || admin_access?
  end

  def start?
    # user should be a group member, assignment should not be closed and not submitted
    assignment.group.group_members.exists?(user_id: user.id) \
      && assignment.status != "closed" \
      && !Project.exists?(author_id: user.id, assignment_id: assignment.id)
  end

  def edit?
    mentor_access? && assignment.status != "closed"
  end

  def reopen?
    raise CustomAuthException, "Project is already open" if assignment.status == "open"

    true
  end

  def close?
    admin_access?
  end

  def can_be_graded?
    mentor_access? && assignment.graded? && (assignment.deadline - Time.current).negative?
  end

  def show_grades?
    show? && assignment.graded? && Time.current > assignment.deadline
  end

  private

    def org_manage?
      group = assignment.group
      return false unless group&.organization

      OrganizationGroupPolicy.new(user, group).manage_assignments?
    end
end
