# frozen_string_literal: true

class NotifyUser
  Result = Struct.new(:success, :type, :first_param, :second)

  # @param [NoticedNotification] notification
  def initialize(notification)
    @notification = notification
    # @type [Assignment]
    @assignment = @notification.params[:assignment]
    # @type [Project]
    @project = @notification.params[:project]
    @contest = @notification.params[:contest]
    @comment = @notification.params[:comment]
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
      when "CommentNotification"
        comment_notification
      else
        Result.new("false", "no_type")
      end
    end

    def star_notification
      Result.new("true", "star", @project.author, @project)
    end

    def fork_notification
      Result.new("true", "fork", @project.author, @project)
    end

    def new_assignment_notification
      Result.new("true", "new_assignment", @assignment.group, @assignment)
    end

    def forum_discourse
      # Forum moved to Discourse; historic forum notifications land there
      # without touching removed forum models.
      Result.new("true", "forum_discourse")
    end

    def contest_notification
      Result.new("true", "new_contest", @contest)
    end

    def contest_winner_notification
      Result.new("true", "contest_winner")
    end

    def comment_notification
      project = @comment&.thread&.commontable
      return Result.new("false", "no_type") unless project

      Result.new("true", "comment", project.author, project)
    end
end
