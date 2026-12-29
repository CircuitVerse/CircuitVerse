# frozen_string_literal: true

class Api::V1::BaseController < ActionController::API
  include Pundit::Authorization
  include CustomErrors
  include ActionController::RequestForgeryProtection
  include ActiveStorage::SetCurrent

  protect_from_forgery with: :exception, if: lambda {
    request.headers["Authorization"].blank? && current_user
  }

  after_action :verify_authorized

  DEFAULT_PER_PAGE = 9

  rescue_from ActionController::ParameterMissing do
    api_error(status: 400, errors: "invalid parameters")
  end

  rescue_from Pundit::NotAuthorizedError do
    unauthorized!
  end

  rescue_from ApplicationPolicy::CustomAuthException do |exception|
    api_error(status: 403, errors: exception.custom_message)
  end

  rescue_from InvalidOAuthToken do
    api_error(status: 401, errors: "OAuth token is invalid")
  end

  rescue_from UnsupportedOAuthProvider do
    api_error(status: 404, errors: "OAuth provider not supported")
  end

  rescue_from ActiveRecord::RecordNotFound do
    api_error(status: 404, errors: "resource not found!")
  end

  rescue_from ActiveRecord::RecordInvalid do
    api_error(status: 422, errors: "resource invalid!")
  end

  rescue_from Pundit::NotAuthorizedError do
    api_error(status: 403, errors: "not authorized for this action")
  end

  rescue_from ActionController::InvalidAuthenticityToken do
    api_error(status: 403, errors: "not authorized for this action")
  end

  def security_transgression_unless(check)
    raise Pundit::NotAuthorizedError unless check
  end

  def unauthorized!
    api_error(status: 403, errors: "not authorized")
  end

  def not_found!
    api_error(status: 404, errors: "resource not found")
  end

  def invalid_resource!(_errors = [])
    api_error(status: 422, errors: "invalid resource")
  end

  MAX_PER_PAGE = 50
  MAX_PAGE_NUMBER = 10_000

  def normalized_page_params
    raw = params.to_unsafe_h["page"]
    page_hash = raw.is_a?(Hash) ? raw : {}
    raw_num = page_hash["number"]
    raw_size = page_hash["size"]
    page_num = (raw_num.is_a?(String) || raw_num.is_a?(Integer)) ? raw_num.to_i : 1
    page_num = 1 if page_num < 1
    per_page = (raw_size.is_a?(String) || raw_size.is_a?(Integer)) ? raw_size.to_i : DEFAULT_PER_PAGE
    per_page = DEFAULT_PER_PAGE if per_page < 1
    per_page = MAX_PER_PAGE if per_page > MAX_PER_PAGE
    { page: page_num, per_page: per_page }
  end

  def paginate(resource)
    opts = normalized_page_params
    resource.paginate(page: opts[:page], per_page: opts[:per_page])
  end

  def link_attrs(resource, base_url)
    {
      self: paginated_url(base_url, resource.current_page),
      first: paginated_url(base_url, 1),
      prev: paginated_url(base_url, resource.previous_page),
      next: paginated_url(base_url, resource.next_page),
      last: paginated_url(base_url, resource.total_pages)
    }
  end

  def api_error(status: 500, errors: [])
    render json: Api::V1::ErrorSerializer.new(status, errors).as_json,
           status: status
  end

  private

    def paginated_url(base_url, page)
      separator = base_url.index("?").nil? ? "?" : "&"
      "#{base_url}#{separator}page[number]=#{page}" if page
    end
end
