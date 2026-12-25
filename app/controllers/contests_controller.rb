# frozen_string_literal: true

class ContestsController < ApplicationController
  skip_after_action :verify_authorized

  before_action :authenticate_user!, except: %i[index show leaderboard]
  before_action :set_contest, only: %i[show leaderboard]
  before_action :set_user_count, only: :show

  def index
    @contests = Contest.order(id: :desc)
                       .paginate(page: params[:page])
                       .limit(Contest.per_page)

    respond_to do |format|
      format.html
      format.json { render json: @contests }
      format.js
    end
  end

  def show
    project_includes = submission_project_includes
    @user_submission = @contest.submissions
                               .includes(project: project_includes)
                               .where(user_id: current_user&.id)
    @submissions     = @contest.submissions
                               .includes(project: project_includes)
                               .where.not(user_id: current_user&.id)
                               .paginate(page: params[:page])
                               .limit(6)

    return unless @contest.completed? && Submission.exists?(contest_id: @contest.id)

    if (contest_winner = ContestWinner.find_by(contest_id: @contest.id))
      @winner = contest_winner.submission
    end
  end

  def leaderboard
    @submissions = @contest.submissions
                           .includes(project: :author)
                           .order(submission_votes_count: :desc, created_at: :asc)
  end

  private

    def set_contest
      @contest = Contest.find(params.expect(:id))
    end

    def set_user_count
      @user_count = Rails.cache.fetch("users/total_count", expires_in: 10.minutes) { User.count }
    end

    def submission_project_includes
      if current_user && @contest.live?
        [:author, { circuit_preview_attachment: :blob }]
      else
        { circuit_preview_attachment: :blob }
      end
    end
end
