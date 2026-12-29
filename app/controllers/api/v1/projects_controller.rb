# frozen_string_literal: true

class Api::V1::ProjectsController < Api::V1::BaseController
  include ActionView::Helpers::SanitizeHelper
  include SimulatorHelper

  skip_after_action :verify_authorized, only: %i[
    index
    search
    user_projects
    user_favourites
    featured_circuits
    create
  ]

  before_action :authenticate_user!, only: %i[
    check_edit_access
    create
    update
    update_circuit
    destroy
    toggle_star
    create_fork
  ]
  before_action :load_index_projects, only: %i[index]
  before_action :load_user_projects, only: %i[user_projects]
  before_action :load_featured_circuits, only: %i[featured_circuits]
  before_action :load_user_favourites, only: %i[user_favourites]
  before_action :search_projects, only: %i[search]
  before_action :set_project, only: %i[
    check_edit_access
    show circuit_data
    update
    destroy
    toggle_star
    create_fork
  ]
  before_action :set_user_project, only: %i[update_circuit]
  before_action :set_options, except: %i[destroy toggle_star]
  before_action :filter, only: %i[index user_projects featured_circuits user_favourites]
  before_action :sort, only: %i[index user_projects featured_circuits user_favourites]

  SORTABLE_FIELDS = %i[view created_at].freeze
  WHITELISTED_INCLUDE_ATTRIBUTES = %i[author collaborators].freeze

  # GET /api/v1/projects
  def index
    if !params.key?(:filter) && params[:sort].to_s.split(",").size <= 1
      render_page_first_index(api_v1_projects_url)
    else
      render_paginated_projects(api_v1_projects_url)
    end
  end

  # GET /api/v1/projects/search?q=:query
  def search
    render_paginated_projects("#{api_v1_projects_search_url}?q=#{params[:q]}")
  end

  # GET /api/v1/users/:id/projects/
  def user_projects
    render_paginated_projects(projects_api_v1_user_url)
  end

  # GET /api/v1/users/:id/favourites
  def user_favourites
    render_paginated_projects(favourites_api_v1_user_url)
  end

  # GET /api/v1/projects/:id/check_edit_access
  def check_edit_access
    authorize @project, :user_access?
    @options = { params: { has_details_access: true } }
    render json: Api::V1::UserSerializer.new(current_user, @options)
  end

  # GET /api/v1/projects/:id
  def show
    authorize @project, :check_view_access?
    @project.increase_views(current_user)
    render json: Api::V1::ProjectSerializer.new(@project, @options)
  end

  # GET /api/v1/projects/:id/circuit_data
  def circuit_data
    authorize @project, :check_view_access?
    circuit_data = ProjectDatum.find_by(project: @project)
    if circuit_data
      render json: circuit_data.data
    else
      render json: { error: "Circuit data unavailabe for the project!" }, status: :not_found
    end
  end

  # POST api/v1/projects
  def create
    @project = Project.new
    @project.build_project_datum.data = sanitize_data(@project, params[:data])
    @project.name = sanitize(params[:name])
    @project.author = current_user

    io_image_file = parse_image_data_url(params[:image])
    attach_circuit_preview(@project, io_image_file)

    if @project.save
      render json: { status: "success", project: @project }, status: :created
    else
      render json: { status: "error", errors: @project.errors.full_messages }, status: :unprocessable_content
    end
  end

  # PATCH /api/v1/projects/:id
  def update
    authorize @project, :check_edit_access?
    params.permit(:project)[:name] = sanitize(project_params[:name])
    @project.update!(project_params)
    if @project.update(project_params)
      render json: Api::V1::ProjectSerializer.new(@project, @options), status: :accepted
    else
      invalid_resource!(@project.errors)
    end
  end

  # PATCH /api/v1/projects/update_circuit
  def update_circuit
    authorize @project, :check_edit_access?

    prepare_project_update
    return if performed?

    attach_new_preview_if_provided

    if @project.save && @project.project_datum.save
      render json: { status: "success", project: @project }, status: :ok
    else
      render json: { status: "error", errors: @project.errors.full_messages }, status: :unprocessable_content
    end
  end

  # DELETE /api/v1/projects/:id
  def destroy
    authorize @project, :author_access?
    @project.destroy!
    head :no_content
  end

  # GET /api/v1/projects/featured
  def featured_circuits
    render_paginated_projects(api_v1_projects_featured_url)
  end

  # POST /api/v1/projects/:id/toggle-star
  def toggle_star
    authorize @project, :check_view_access?
    if @project.toggle_star(current_user)
      render json: { message: "Starred successfully!" }, status: :ok
    else
      render json: { message: "Unstarred successfully!" }, status: :ok
    end
  end

  # /api/v1/projects/:id/fork
  def create_fork
    authorize @project, :check_view_access?
    authorize @project, :create_fork?
    if current_user.id == @project.author_id
      api_error(status: 409, errors: "Cannot fork your own project!")
    else
      @forked_project = @project.fork(current_user)
      render json: Api::V1::ProjectSerializer.new(@forked_project, @options)
    end
  end

  private

    def parse_single_sort_sql
      raw = params[:sort].to_s.strip
      return ["id", "ASC"] if raw.empty?

      dir = raw.start_with?("-") ? "DESC" : "ASC"
      col = raw.delete_prefix("-")
      return ["id", "ASC"] unless %w[view created_at].include?(col)

      [col, dir]
    end

    def render_page_first_index(base_url)
      opts = normalized_page_params
      page = opts[:page]
      per_page = opts[:per_page]
      offset = (page - 1) * per_page
      col, dir = parse_single_sort_sql
      order_clause = col == "id" ? "id #{dir}" : "#{col} #{dir}, id #{dir}"
      conn = ActiveRecord::Base.connection

      if current_user.nil?
        total = Project.open.count
        page_ids = conn.select_values(
          "SELECT id FROM projects WHERE project_access_type = 'Public' ORDER BY #{order_clause} LIMIT #{per_page} OFFSET #{offset}"
        ).map(&:to_i)
        visible_scope = Project.open
      else
        uid = current_user.id.to_i
        lim = offset + per_page
        priv_total = Project.where(author_id: uid).where.not(project_access_type: "Public").count
        total = Project.open.count + priv_total
        sql = if priv_total.zero?
          "SELECT id FROM projects WHERE project_access_type = 'Public' ORDER BY #{order_clause} LIMIT #{per_page} OFFSET #{offset}"
        elsif col == "id"
          "SELECT id FROM ((SELECT id FROM projects WHERE project_access_type = 'Public' ORDER BY id #{dir} LIMIT #{lim}) "           "UNION ALL (SELECT id FROM projects WHERE author_id = #{uid} AND project_access_type <> 'Public' ORDER BY id #{dir} LIMIT #{lim})) u "           "ORDER BY id #{dir} LIMIT #{per_page} OFFSET #{offset}"
        else
          "SELECT id FROM ((SELECT id, #{col} FROM projects WHERE project_access_type = 'Public' ORDER BY #{order_clause} LIMIT #{lim}) "           "UNION ALL (SELECT id, #{col} FROM projects WHERE author_id = #{uid} AND project_access_type <> 'Public' ORDER BY #{order_clause} LIMIT #{lim})) u "           "ORDER BY #{order_clause} LIMIT #{per_page} OFFSET #{offset}"
        end
        page_ids = conn.select_values(sql).map(&:to_i)
        visible_scope = Project.open.or(Project.by(uid))
      end

      by_id = if page_ids.any?
        visible_scope.where(id: page_ids)
                     .includes(:author, :tags, :collaborators, :comment_thread)
                     .with_attached_circuit_preview
                     .index_by(&:id)
      else
        {}
      end
      records = page_ids.filter_map { |id| by_id[id] }
      paginated = WillPaginate::Collection.create(page, per_page, total) { |pager| pager.replace(records) }
      if current_user && records.any?
        project_ids = records.map(&:id)
        @options[:params][:starred_project_ids] = Star.where(user_id: current_user.id, project_id: project_ids).pluck(:project_id).to_set
        thread_ids = records.filter_map { |p| p.association(:comment_thread).loaded? ? p.association(:comment_thread).target&.id : p.comment_thread&.id }
        @options[:params][:subscribed_thread_ids] = thread_ids.any? ? current_user.comment_subscriptions.where(thread_id: thread_ids).pluck(:thread_id).to_set : Set.new
      end
      @options[:links] = link_attrs(paginated, base_url)
      render json: Api::V1::ProjectSerializer.new(paginated, @options)
    end

    def render_paginated_projects(base_url)
      rel = if @projects.is_a?(ActiveRecord::Relation)
        @projects.includes(:author, :tags, :collaborators, :comment_thread).with_attached_circuit_preview
      else
        @projects
      end
      paginated = paginate(rel)
      records = paginated.to_a
      if current_user && records.any?
        project_ids = records.map(&:id)
        @options[:params][:starred_project_ids] = Star.where(user_id: current_user.id, project_id: project_ids).pluck(:project_id).to_set
        thread_ids = records.filter_map { |p| p.association(:comment_thread).loaded? ? p.association(:comment_thread).target&.id : p.comment_thread&.id }
        @options[:params][:subscribed_thread_ids] = thread_ids.any? ? current_user.comment_subscriptions.where(thread_id: thread_ids).pluck(:thread_id).to_set : Set.new
      end
      @options[:links] = link_attrs(paginated, base_url)
      render json: Api::V1::ProjectSerializer.new(paginated, @options)
    end

    def prepare_project_update
      build_project_datum
      @project.name = sanitize(params[:name])

      return if @project.valid? && @project.project_datum.valid?

      render json: {
        status: "error",
        errors: @project.errors.full_messages + @project.project_datum.errors.full_messages
      }, status: :unprocessable_content
    end

    def attach_new_preview_if_provided
      @project.circuit_preview.purge if @project.circuit_preview.attached?
      io_image_file = parse_image_data_url(params[:image])
      attach_circuit_preview(@project, io_image_file)
    end

    def set_project
      if params[:user_id]
        @author = User.find(params.expect(:user_id))
        @project = @author.projects.friendly.find(params.expect(:id))
      else
        @project = Project.friendly.find(params.expect(:id))
        @author = @project.author
      end
    end

    # Update circuit data Related methods

    def set_user_project
      @project = Project.friendly.find(params.expect(:id))
      authorize @project, :edit_access?
    end

    def build_project_datum
      datum = @project.project_datum || @project.build_project_datum
      datum.data = sanitize_data(@project, params[:data])
    end

    DATA_URL_PREFIX = "data:image/jpeg;base64,"
    private_constant :DATA_URL_PREFIX

    def parse_image_data_url(data_url)
      str = data_url[DATA_URL_PREFIX.length..]
      return nil if str.to_s.empty?

      jpeg = Base64.decode64(str)
      StringIO.new(jpeg)
    end

    def attach_circuit_preview(project, image_file)
      return unless image_file

      project.circuit_preview.attach(
        io: image_file,
        filename: "preview_#{Time.zone.now.to_f.to_s.sub('.', '')}.jpeg",
        content_type: "image/jpeg"
      )
    end

    def load_index_projects
      @projects = if current_user.nil?
        Project.open
      else
        Project.open.or(Project.by(current_user.id))
      end
    end

    def load_user_projects
      # if user is not authenticated or authenticated as some other user
      # return only user's public projects else all
      @projects = if current_user.nil? || current_user.id != params[:id].to_i
        Project.open.by(params[:id])
      else
        current_user.projects
      end
    end

    def load_user_favourites
      @projects = Project.joins(:stars)
                         .where(stars: { user_id: params[:id].to_i })

      # if user is not authenticated or authenticated as some other user
      # return only user's public favourites else all
      @projects = if current_user.nil? || current_user.id != params[:id].to_i
        @projects.open
      else
        @projects
      end
    end

    def load_featured_circuits
      @projects = Project.joins(:featured_circuit).all
    end

    def search_projects
      opts = normalized_page_params
      query_params = { q: params[:q], page: opts[:page], per_page: opts[:per_page] }
      @projects = ProjectsQuery.new(query_params, Project.public_and_not_forked).results
    end

    # include=author
    def include_resource
      params.expect(:include).split(",")
            .map { |resource| resource.strip.to_sym }
            .select { |resource| WHITELISTED_INCLUDE_ATTRIBUTES.include?(resource) }
    end

    def set_options
      @options = {}
      @options[:include] = include_resource if params.key?(:include)
      @options[:params] = {
        current_user: current_user,
        only_name: true
      }
    end

    def filter
      @projects = @projects.tagged_with(params[:filter][:tag]) if params.key?(:filter)
    end

    def sort
      return unless params.key?(:sort)

      @projects = @projects.order(SortingHelper.sort_fields(params[:sort], SORTABLE_FIELDS))
    end

    def project_params
      params.expect(project: %i[name project_access_type description tag_list])
    end
end
# rubocop:enable Metrics/ClassLength
