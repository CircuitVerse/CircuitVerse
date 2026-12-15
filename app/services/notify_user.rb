# frozen_string_literal: true

class NotifyUser
  Result = Struct.new(:success, :type, :first_param, :second)

  # @param [NoticedNotification] notification
  def initialize(notification)
    @notification = notification
    params = @notification.params
    params = {} unless params.is_a?(Hash)

    # @type [Assignment]
    @assignment = params[:assignment]
    # @type [Project]
    @project = params[:project]
    @contest = params[:contest]
  end

  # @return [Result]
  def call
    type_check
  end

  private

    # @return [Result]
    def type_check # rubocop:disable Metrics/MethodLength
      case @notification.type
      when "StarNotification"
        star_notification
      when "ForkNotification"
        fork_notification
      when "NewAssignmentNotification"
        new_assignment_notification
      when "ForumCommentNotification", "ForumThreadNotification"
        forum_discourse
      when "ContestNotification"
        contest_notification
      when "ContestWinnerNotification"
        contest_winner_notification
      else
        Result.new("false", "no_type")
      end
    end

    def star_notification
      project_notification("star")
    end

    def fork_notification
      project_notification("fork")
    end

    def project_notification(notification_type)
      return missing_resource unless @project&.author

      Result.new("true", notification_type, @project.author, @project)
    end

    def new_assignment_notification
      return missing_resource unless @assignment&.group

      Result.new("true", "new_assignment", @assignment.group, @assignment)
    end

    def forum_discourse
      # Forum moved to Discourse; historic forum notifications land there
      # without touching removed forum models.
      Result.new("true", "forum_discourse")
    end

    def contest_notification
      return missing_resource unless @contest

      Result.new("true", "new_contest", @contest)
    end

    def contest_winner_notification
      Result.new("true", "contest_winner")
    end

    def missing_resource
      Result.new("false", "resource_missing")
    end
end
