# frozen_string_literal: true

class Api::V1::CommentsController < Api::V1::BaseController
  skip_after_action :verify_authorized

  before_action :authenticate_user!, except: %i[index]
  before_action :load_index_resource, only: %i[index]
  before_action :load_create_resource, only: %i[create]
  before_action :set_comment_and_thread, except: %i[index create]
  before_action :set_options

  # GET /api/v1/threads/:thread_id/comments
  def index
    paginated = paginate(@comment_thread.comments.includes(:creator, :editor, :votes_for))
    paginated.each { |c| c.association(:thread).target = @comment_thread }
    @options[:links] = link_attrs(paginated, api_v1_thread_comments_url)
    render json: Api::V1::CommentSerializer.new(paginated, @options)
  end

  # POST /api/v1/threads/:thread_id/comments
  def create
    if @comment.save
      @comment_thread.subscribe(current_user)
      render json: Api::V1::CommentSerializer.new(@comment, @options), status: :created
    else
      api_error(status: 422, errors: @comment.errors)
    end
  end

  # PUT/PATCH /api/v1/comments/:id
  def update
    @comment.editor = current_user
    @comment.body = params.dig(:comment, :body)
    security_transgression_unless @comment.can_be_edited_by?(current_user)

    if @comment.save
      render json: Api::V1::CommentSerializer.new(@comment, @options), status: :accepted
    else
      api_error(status: 422, errors: @comment.errors)
    end
  end

  # PUT /api/v1/comments/:id/delete
  def delete
    security_transgression_unless @comment.can_be_deleted_by?(current_user)

    if @comment.delete_by(current_user)
      head :no_content
    else
      api_error(status: 409, errors: "already deleted")
    end
  end

  # PUT /api/v1/comments/:id/undelete
  def undelete
    security_transgression_unless @comment.can_be_deleted_by?(current_user)

    if @comment.undelete_by(current_user)
      render json: Api::V1::CommentSerializer.new(@comment, @options)
    else
      api_error(status: 404, errors: "comment does not exists")
    end
  end

  # PUT /api/v1/comments/:id/upvote
  def upvote
    security_transgression_unless @comment.can_be_voted_on_by?(current_user)

    @comment.upvote_from current_user
    render json: { message: "comment upvoted" }
  end

  # PUT /api/v1/comments/:id/downvote
  def downvote
    security_transgression_unless @comment.can_be_voted_on_by?(current_user)

    @comment.downvote_from current_user
    render json: { message: "comment downvoted" }
  end

  # PUT /api/v1/comments/:id/unvote
  def unvote
    security_transgression_unless @comment.can_be_voted_on_by?(current_user)

    @comment.unvote voter: current_user
    render json: { message: "comment unvoted" }
  end

  private

    def load_index_resource
      @comment_thread = CommentThread.find(params.expect(:thread_id))
      @project = @comment_thread.commontable
      security_transgression_unless @project.project_access_type == "Public" \
                                    || (current_user && @project.author == current_user \
                                    && @comment_thread.can_be_read_by?(current_user))
    end

    def load_create_resource
      @comment_thread = CommentThread.find(params.expect(:thread_id))
      security_transgression_unless @comment_thread.can_be_read_by? current_user

      @comment = Comment.new(
        thread: @comment_thread, creator: current_user, body: params.dig(:comment, :body)
      )
      security_transgression_unless @comment.can_be_created_by?(current_user)
    end

    def set_comment_and_thread
      @comment = Comment.find(params.expect(:id))
      @comment_thread = @comment.thread
    end

    def set_options
      @options = {}
      @options[:params] = { current_user: current_user }
    end
end
